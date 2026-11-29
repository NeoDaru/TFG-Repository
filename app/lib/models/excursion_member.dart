import 'excursion_role.dart';

class ExcursionMember {
  const ExcursionMember({
    required this.userId,
    required this.name,
    required this.role,
    required this.joinedAt,
    required this.isMe,
  });

  final String userId;
  final String name;
  final ExcursionRole role;
  final DateTime joinedAt;
  final bool isMe;

  factory ExcursionMember.fromMap(
      Map<String, dynamic> map, {
        required String currentUserId,
      }) {
    final userId = map['user_id'] as String;
    return ExcursionMember(
      userId: userId,
      name: ((map['name'] as String?) ?? '').trim(),
      role: ExcursionRole.fromCode(map['role'] as String),
      joinedAt: DateTime.parse(map['joined_at'] as String).toLocal(),
      isMe: userId == currentUserId,
    );
  }

  String get displayName => name.isEmpty ? 'Sin nombre' : name;
}