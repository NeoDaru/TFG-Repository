import '../core/supabase_client.dart';
import '../models/schedule.dart';

class ScheduleRepository {
  Future<List<Schedule>> getByExcursion(String excursionId) async {
    final rows = await supabase
        .from('schedules')
        .select(
      'id, scheduled_at, label, meeting_points!inner(id, name, excursion_id)',
    )
        .eq('meeting_points.excursion_id', excursionId)
        .order('scheduled_at', ascending: true)
        .order('created_at', ascending: true);
    return rows.map<Schedule>(Schedule.fromMap).toList();
  }
  
  Future<String> create({
    required String meetingPointId,
    required DateTime scheduledAt,
    required String label,
  }) async {
    final id = await supabase.rpc('create_schedule', params: {
      'p_meeting_point_id': meetingPointId,
      'p_scheduled_at': scheduledAt.toUtc().toIso8601String(),
      'p_label': label,
    });
    return id as String;
  }

  Future<void> update({
    required String id,
    required String meetingPointId,
    required DateTime scheduledAt,
    required String label,
  }) async {
    await supabase.rpc('update_schedule', params: {
      'p_schedule_id': id,
      'p_meeting_point_id': meetingPointId,
      'p_scheduled_at': scheduledAt.toUtc().toIso8601String(),
      'p_label': label,
    });
  }

  Future<void> delete(String id) async {
    await supabase.rpc('delete_schedule', params: {'p_schedule_id': id});
  }
}