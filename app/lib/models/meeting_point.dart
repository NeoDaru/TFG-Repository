class MeetingPoint {
  const MeetingPoint({
    required this.id,
    required this.name,
    required this.description,
    required this.latitude,
    required this.longitude,
  });

  final String id;
  final String name;
  final String description;
  final double latitude;
  final double longitude;

  factory MeetingPoint.fromMap(Map<String, dynamic> map) {
    return MeetingPoint(
      id: map['id'] as String,
      name: map['name'] as String,
      description: (map['description'] as String?) ?? '',
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
    );
  }
}