import '../logic/slot_id.dart';

class Workshop {
  const Workshop({
    required this.id,
    required this.name,
    this.address = '',
    required this.pricePerHourEur,
    this.tools = const [],
    required this.hours,
  });

  final String id;
  final String name;
  final String address;
  final double pricePerHourEur;
  final List<String> tools;
  final OpeningHours hours;

  factory Workshop.fromMap(String id, Map<String, dynamic> m) => Workshop(
    id: id,
    name: m['name'] as String? ?? '',
    address: m['address'] as String? ?? '',
    pricePerHourEur: (m['pricePerHourEur'] as num?)?.toDouble() ?? 0,
    tools: (m['tools'] as List?)?.map((e) => e.toString()).toList() ?? const [],
    hours: OpeningHours(
      openDays: (m['openDays'] as List?)?.map((e) => (e as num).toInt()).toList() ?? const [],
      openHour: (m['openHour'] as num?)?.toInt() ?? 0,
      closeHour: (m['closeHour'] as num?)?.toInt() ?? 0,
      slotMinutes: (m['slotMinutes'] as num?)?.toInt() ?? 60,
    ),
  );
}

class Booking {
  const Booking({
    required this.id,
    required this.userId,
    required this.workshopId,
    required this.startAt,
  });

  /// `<workshopId>_yyyyMMdd_HHmm` (A2).
  final String id;
  final String userId;
  final String workshopId;
  final DateTime startAt;

  factory Booking.fromMap(String id, Map<String, dynamic> m) => Booking(
    id: id,
    userId: m['userId'] as String? ?? '',
    workshopId: m['workshopId'] as String? ?? '',
    startAt: m['startAt'] as DateTime? ?? DateTime.fromMillisecondsSinceEpoch(0),
  );
}
