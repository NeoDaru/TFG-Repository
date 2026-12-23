import '../core/supabase_client.dart';
import '../models/meeting_point.dart';

class MeetingPointRepository {
  Future<List<MeetingPoint>> getByExcursion(String excursionId) async {
    final rows = await supabase
        .from('meeting_points')
        .select('id, name, description, latitude, longitude')
        .eq('excursion_id', excursionId)
        .order('created_at', ascending: true);
    return rows.map<MeetingPoint>(MeetingPoint.fromMap).toList();
  }

  Future<String> create({
    required String excursionId,
    required String name,
    required String description,
    required double latitude,
    required double longitude,
  }) async {
    final id = await supabase.rpc('create_meeting_point', params: {
      'p_excursion_id': excursionId,
      'p_name': name,
      'p_description': description,
      'p_latitude': latitude,
      'p_longitude': longitude,
    });
    return id as String;
  }

  Future<void> update({
    required String id,
    required String name,
    required String description,
    required double latitude,
    required double longitude,
  }) async {
    await supabase.rpc('update_meeting_point', params: {
      'p_meeting_point_id': id,
      'p_name': name,
      'p_description': description,
      'p_latitude': latitude,
      'p_longitude': longitude,
    });
  }

  Future<void> delete(String id) async {
    await supabase.rpc('delete_meeting_point', params: {
      'p_meeting_point_id': id,
    });
  }
}