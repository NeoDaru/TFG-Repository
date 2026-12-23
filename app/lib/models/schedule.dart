class Schedule {
  const Schedule({
    required this.id,
    required this.meetingPointId,
    required this.meetingPointName,
    required this.scheduledAt,
    required this.label,
  });

  final String id;
  final String meetingPointId;
  final String meetingPointName;
  final DateTime scheduledAt;
  final String label;
  
  factory Schedule.fromMap(Map<String, dynamic> map) {
    final point = map['meeting_points'] as Map<String, dynamic>;
    return Schedule(
      id: map['id'] as String,
      meetingPointId: point['id'] as String,
      meetingPointName: point['name'] as String,
      scheduledAt: DateTime.parse(map['scheduled_at'] as String).toLocal(),
      label: (map['label'] as String?) ?? '',
    );
  }
}