import 'dart:async';

import 'package:flutter/foundation.dart';

import '../logic/investment.dart';
import '../logic/reminders.dart';
import '../logic/service_due.dart';
import '../models/catalog.dart';
import '../models/order.dart';
import '../models/service_record.dart';
import '../models/vehicle.dart';
import '../repositories/garage_repository.dart';
import '../repositories/local_repository.dart';
import '../repositories/order_repository.dart';
import 'write_result.dart';
import '../l10n/lang.dart';

class TaskDue {
  const TaskDue(this.task, this.due, this.lastRecord);
  final ServiceTask task;
  final DueResult due;
  final ServiceRecord? lastRecord;
}

/// Vehicles, the selected vehicle, service records and orders of the signed-in user.
class GarageViewModel extends ChangeNotifier {
  GarageViewModel(this._garage, this._orders, this._local, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now {
    _init();
  }

  final GarageRepository _garage;
  final OrderRepository _orders;
  final LocalRepository _local;
  final DateTime Function() _clock;

  StreamSubscription<List<Vehicle>>? _vehiclesSub;
  StreamSubscription<List<PartOrder>>? _ordersSub;
  final Map<String, StreamSubscription<List<ServiceRecord>>> _serviceSubs = {};

  List<Vehicle> vehicles = const [];
  bool loading = true;
  String? error;
  String? _selectedId;

  final Map<String, List<ServiceRecord>> _services = {};
  List<PartOrder> orders = const [];
  bool ordersLoading = true;
  String? ordersError;

  Vehicle? get selectedVehicle {
    if (vehicles.isEmpty) return null;
    return vehicles.firstWhere((v) => v.id == _selectedId, orElse: () => vehicles.first);
  }

  Vehicle? vehicleById(String id) {
    for (final v in vehicles) {
      if (v.id == id) return v;
    }
    return null;
  }

  List<ServiceRecord> servicesOf(String vehicleId) => _services[vehicleId] ?? const [];
  bool servicesLoaded(String vehicleId) => _services.containsKey(vehicleId);

  Future<void> _init() async {
    _selectedId = await _local.loadSelectedVehicleId();
    _vehiclesSub = _garage.watchVehicles().listen(_onVehicles, onError: (_) {
      loading = false;
      error = tr('Vozil ni bilo mogoče naložiti', 'Vehicles could not be loaded');
      notifyListeners();
    });
    _ordersSub = _orders.watchOrders().listen(
      (list) {
        orders = list;
        ordersLoading = false;
        ordersError = null;
        notifyListeners();
      },
      onError: (_) {
        ordersLoading = false;
        ordersError = tr('Naročil ni bilo mogoče naložiti', 'Orders could not be loaded');
        notifyListeners();
      },
    );
  }

  void _onVehicles(List<Vehicle> list) {
    vehicles = list;
    loading = false;
    error = null;
    final ids = list.map((v) => v.id).toSet();
    for (final id in ids) {
      _serviceSubs[id] ??= _garage.watchServices(id).listen((records) {
        _services[id] = records;
        notifyListeners();
      }, onError: (_) {});
    }
    for (final id in _serviceSubs.keys.toList()) {
      if (!ids.contains(id)) {
        _serviceSubs.remove(id)?.cancel();
        _services.remove(id);
      }
    }
    notifyListeners();
  }

  Future<void> selectVehicle(String id) async {
    _selectedId = id;
    notifyListeners();
    await _local.saveSelectedVehicleId(id);
  }

  Future<WriteResult> addVehicle(Vehicle v) async {
    final r = _garage.addVehicle(v);
    if (_selectedId == null || vehicleById(_selectedId!) == null) {
      await selectVehicle(r.id);
    }
    return awaitWrite(r.done);
  }

  Future<WriteResult> updateVehicle(Vehicle v) => awaitWrite(_garage.updateVehicle(v));

  /// Deletes the vehicle and its service log. Its orders stay in the order history.
  Future<WriteResult> deleteVehicle(Vehicle v) => awaitWrite(_garage.deleteVehicle(v.id));

  /// Lowest odometer allowed when editing [v]: the highest km in its service log (US-02).
  int minOdometerOf(Vehicle v) =>
      servicesOf(v.id).fold(0, (m, s) => s.odometerKm > m ? s.odometerKm : m);

  Future<WriteResult> addService(Vehicle v, ServiceRecord record) =>
      awaitWrite(_garage.addService(v, record));

  Future<WriteResult> updateService(Vehicle v, ServiceRecord record) =>
      awaitWrite(_garage.updateService(v, record));

  Future<WriteResult> deleteService(Vehicle v, ServiceRecord record) =>
      awaitWrite(_garage.deleteService(v.id, record.id));

  /// US-12: only orders that are still placed can be cancelled by the user.
  bool canCancel(PartOrder o) => o.status == 'placed';

  Future<WriteResult> cancelOrder(PartOrder o) => awaitWrite(_orders.cancelOrder(o.id));

  // A4
  double investedIn(Vehicle v) => computeInvested(
    purchasePriceEur: v.purchasePriceEur,
    serviceCosts: servicesOf(v.id).map((s) => s.costEur),
    orders: orders.where((o) => o.vehicleId == v.id).map((o) => (o.totalEur, o.status)),
  );

  double serviceCostsOf(Vehicle v) =>
      servicesOf(v.id).fold(0.0, (sum, s) => sum + (s.costEur ?? 0));

  double ordersTotalOf(Vehicle v) => orders
      .where((o) => o.vehicleId == v.id && o.status != 'cancelled')
      .fold(0.0, (sum, o) => sum + o.totalEur);

  GarageTotals garageTotals(double? Function(Vehicle) valueOf) =>
      computeGarageTotals(vehicles.map((v) => (investedIn(v), valueOf(v))));

  // A1: compatible tasks of the vehicle, most urgent first, tasks without records last.
  List<TaskDue> dueTasks(Vehicle v, List<ServiceTask> compatibleTasks) {
    final records = servicesOf(v.id);
    final today = _clock();
    final items = compatibleTasks.map((t) {
      ServiceRecord? last;
      for (final r in records) {
        if (r.taskId != t.id) continue;
        if (last == null || r.date.isAfter(last.date)) last = r;
      }
      final due = computeDue(
        lastDate: last?.date,
        lastKm: last?.odometerKm,
        intervalKm: t.intervalKm,
        intervalMonths: t.intervalMonths,
        currentKm: v.odometerKm,
        today: today,
      );
      return TaskDue(t, due, last);
    });
    return sortByUrgency(items, (i) => i.due);
  }

  /// Current state of every compatible task of every vehicle, for US-11.
  List<ReminderItem> reminderItems(List<ServiceTask> Function(Vehicle) tasksFor) => [
    for (final v in vehicles)
      if (servicesLoaded(v.id))
        for (final t in dueTasks(v, tasksFor(v)))
          ReminderItem(key: '${v.id}/${t.task.id}', title: '${t.task.name} (${v.label})', status: t.due.status),
  ];

  @override
  void dispose() {
    _vehiclesSub?.cancel();
    _ordersSub?.cancel();
    for (final s in _serviceSubs.values) {
      s.cancel();
    }
    super.dispose();
  }
}
