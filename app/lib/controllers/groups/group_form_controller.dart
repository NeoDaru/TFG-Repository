import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../repositories/group_repository.dart';

class GroupFormController extends ChangeNotifier {
  GroupFormController(this._repository, this.excursionId);
  final GroupRepository _repository;
  final String excursionId;

  bool isSaving = false;
  String? error;

  Future<bool> create({
    required String name,
    required List<String> coordinatorIds,
  }) async {
    isSaving = true;
    error = null;
    notifyListeners();

    var success = false;
    try {
      await _repository.create(
        excursionId: excursionId,
        name: name,
        coordinatorIds: coordinatorIds,
      );
      success = true;
    } catch (e) {
      debugPrint('CREATE GROUP ERROR: $e'); // temporal
      error = _messageFor(e);
    }

    isSaving = false;
    notifyListeners();
    return success;
  }

  String _messageFor(Object e) {
    if (e is PostgrestException) {
      switch (e.message) {
        case 'duplicate_group':
          return 'Ya existe un grupo con ese nombre en esta excursión';
        case 'coordinator_required':
          return 'Elige al menos un coordinador para el grupo';
        case 'invalid_coordinator':
          return 'Alguno de los coordinadores elegidos ya no coordina esta excursión';
        case 'excursion_closed':
          return 'Esta excursión ya ha finalizado o ha sido cancelada';
        case 'Not allowed':
          return 'Solo los coordinadores pueden crear grupos';
      }
    }
    return 'No se pudo crear el grupo.';
  }
}