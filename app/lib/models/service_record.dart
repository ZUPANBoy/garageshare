class ServiceRecord {
  const ServiceRecord({
    required this.id,
    this.taskId,
    required this.title,
    required this.date,
    required this.odometerKm,
    this.costEur,
    this.note,
  });

  final String id;
  final String? taskId;
  final String title;
  final DateTime date;
  final int odometerKm;
  final double? costEur;
  final String? note;

  factory ServiceRecord.fromMap(String id, Map<String, dynamic> m) => ServiceRecord(
    id: id,
    taskId: m['taskId'] as String?,
    title: m['title'] as String? ?? '',
    date: m['date'] as DateTime? ?? DateTime.fromMillisecondsSinceEpoch(0),
    odometerKm: (m['odometerKm'] as num?)?.toInt() ?? 0,
    costEur: (m['costEur'] as num?)?.toDouble(),
    note: m['note'] as String?,
  );

  Map<String, dynamic> toMap() => {
    if (taskId != null) 'taskId': taskId,
    'title': title,
    'date': date,
    'odometerKm': odometerKm,
    if (costEur != null) 'costEur': costEur,
    if (note != null && note!.isNotEmpty) 'note': note,
  };
}
