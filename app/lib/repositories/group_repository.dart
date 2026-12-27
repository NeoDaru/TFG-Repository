import '../core/supabase_client.dart';
import '../models/excursion_group.dart';

class GroupRepository {
  Future<List<ExcursionGroup>> getByExcursion(String excursionId) async {
    final rows = await supabase
        .from('excursion_groups')
        .select('id, name, group_coordinators(user_id)')
        .eq('excursion_id', excursionId)
        .order('created_at', ascending: true);
    return rows.map<ExcursionGroup>(ExcursionGroup.fromMap).toList();
  }

  Future<String> create({
    required String excursionId,
    required String name,
    required List<String> coordinatorIds,
  }) async {
    final id = await supabase.rpc('create_group', params: {
      'p_excursion_id': excursionId,
      'p_name': name,
      'p_coordinator_ids': coordinatorIds,
    });
    return id as String;
  }
}