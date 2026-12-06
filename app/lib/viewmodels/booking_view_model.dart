import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseException;
import 'package:flutter/foundation.dart';

import '../logic/rating.dart';
import '../logic/slot_id.dart';
import '../models/booking.dart';
import '../repositories/booking_repository.dart';
import '../l10n/lang.dart';

enum SlotState { free, taken, mine, past }

/// Workshops, live occupied slots and the user's bookings (US-06, US-12).
class BookingViewModel extends ChangeNotifier {
  BookingViewModel(this._repo, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now {
    _mineSub = _repo.watchMyBookings().listen(
      (list) {
        myBookings = list;
        myLoading = false;
        myError = null;
        notifyListeners();
      },
      onError: (_) {
        myLoading = false;
        myError = tr('Rezervacij ni bilo mogoče naložiti', 'Bookings could not be loaded');
        notifyListeners();
      },
    );
  }

  final BookingRepository _repo;
  final DateTime Function() _clock;
  StreamSubscription<List<Booking>>? _mineSub;
  StreamSubscription<List<Booking>>? _workshopSub;
  StreamSubscription<List<(String, String, int)>>? _ratingsSub;
  List<(String, String, int)> _ratings = const [];

  List<Workshop> workshops = const [];
  bool workshopsLoading = false;
  String? workshopsError;

  List<Booking> myBookings = const [];
  bool myLoading = true;
  String? myError;

  String? _watchedWorkshop;
  Set<String> _takenIds = {};
  Set<String> _myIds = {};
  bool busy = false;

  DateTime get now => _clock();

  Workshop? workshopById(String id) {
    for (final w in workshops) {
      if (w.id == id) return w;
    }
    return null;
  }

  /// US-14: average and count of the ratings of a workshop.
  RatingSummary ratingOf(String workshopId) =>
      summarizeRatings(_ratings.where((r) => r.$1 == workshopId).map((r) => r.$3));

  /// Stars the signed-in user gave the workshop, or null.
  int? myStars(String workshopId) {
    for (final r in _ratings) {
      if (r.$1 == workshopId && r.$2 == _repo.uid) return r.$3;
    }
    return null;
  }

  /// Returns null on success (also when queued offline), otherwise the message to show.
  Future<String?> rate(Workshop w, int stars) async {
    try {
      await _repo.rate(w.id, stars).timeout(const Duration(seconds: 3));
    } on TimeoutException {
      // Saved locally, syncs when online.
    } catch (_) {
      return tr('Ocene ni bilo mogoče shraniti. Poskusite znova.', 'The rating could not be saved. Try again.');
    }
    return null;
  }

  Future<void> loadWorkshops() async {
    _ratingsSub ??= _repo.watchRatings().listen((list) {
      _ratings = list;
      notifyListeners();
    }, onError: (_) {});
    if (workshopsLoading || workshops.isNotEmpty) return;
    // No notify here: this is called from initState, and the flag is read by the first build.
    workshopsLoading = true;
    workshopsError = null;
    try {
      workshops = await _repo.loadWorkshops();
    } catch (_) {
      workshopsError = tr('Delavnic ni bilo mogoče naložiti', 'Workshops could not be loaded');
    }
    workshopsLoading = false;
    notifyListeners();
  }

  /// Starts listening to the occupied slots of a workshop.
  void watchWorkshop(String workshopId) {
    if (_watchedWorkshop == workshopId) return;
    _watchedWorkshop = workshopId;
    _workshopSub?.cancel();
    _takenIds = {};
    _workshopSub = _repo.watchWorkshopBookings(workshopId).listen((list) {
      _takenIds = list.map((b) => b.id).toSet();
      _myIds = list.where((b) => b.userId == _repo.uid).map((b) => b.id).toSet();
      notifyListeners();
    }, onError: (_) {});
  }

  /// Days with at least one slot in the next [days] days.
  List<DateTime> openDays(Workshop w, {int days = 14}) {
    final today = DateTime(now.year, now.month, now.day);
    return [
      for (var i = 0; i < days; i++)
        if (w.hours.openDays.contains(today.add(Duration(days: i)).weekday)) today.add(Duration(days: i)),
    ];
  }

  List<(DateTime, SlotState)> slots(Workshop w, DateTime day) => [
    for (final t in slotsOfDay(day, w.hours))
      (t, _stateOf(w, t)),
  ];

  SlotState _stateOf(Workshop w, DateTime t) {
    final id = slotId(w.id, t);
    if (_myIds.contains(id)) return SlotState.mine;
    if (_takenIds.contains(id)) return SlotState.taken;
    if (!isBookableSlot(t, w.hours, now: now)) return SlotState.past;
    return SlotState.free;
  }

  /// Returns null on success, otherwise the message to show.
  Future<String?> book(Workshop w, DateTime start) async {
    if (!isBookableSlot(start, w.hours, now: now)) return tr('Termina ni mogoče izbrati', 'This slot cannot be chosen');
    busy = true;
    notifyListeners();
    String? error;
    try {
      await _repo.book(w.id, start).timeout(const Duration(seconds: 10));
    } on SlotTakenException {
      error = tr('Termin je medtem že zaseden', 'The slot has just been taken');
    } on TimeoutException {
      error = tr('Ni povezave z internetom', 'No internet connection');
    } on FirebaseException catch (e) {
      error = switch (e.code) {
        'unavailable' => tr('Ni povezave z internetom', 'No internet connection'),
        // The rules deny a create on an existing document (someone else was faster).
        'permission-denied' || 'aborted' || 'already-exists' => tr('Termin je medtem že zaseden', 'The slot has just been taken'),
        _ => tr('Rezervacija ni uspela. Poskusite znova.', 'Booking failed. Try again.'),
      };
    } catch (_) {
      error = tr('Rezervacija ni uspela. Poskusite znova.', 'Booking failed. Try again.');
    }
    busy = false;
    notifyListeners();
    return error;
  }

  Future<String?> cancel(Booking b) async {
    try {
      await _repo.cancel(b.id).timeout(const Duration(seconds: 3));
    } on TimeoutException {
      // Deleted locally, syncs when online.
    } catch (_) {
      return tr('Preklic ni uspel. Poskusite znova.', 'Cancelling failed. Try again.');
    }
    return null;
  }

  @override
  void dispose() {
    _mineSub?.cancel();
    _workshopSub?.cancel();
    _ratingsSub?.cancel();
    super.dispose();
  }
}
