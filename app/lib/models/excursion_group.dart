class ExcursionGroup {
  const ExcursionGroup({
    required this.id,
    required this.name,
    required this.coordinatorIds,
  });

  final String id;
  final String name;
  final List<String> coordinatorIds;
  
  factory ExcursionGroup.fromMap(Map<String, dynamic> map) {
    final coordinators = (map['group_coordinators'] as List?) ?? const [];
    return ExcursionGroup(
      id: map['id'] as String,
      name: map['name'] as String,
      coordinatorIds: [
        for (final row in coordinators)
          (row as Map<String, dynamic>)['user_id'] as String,
      ],
    );
  }
}