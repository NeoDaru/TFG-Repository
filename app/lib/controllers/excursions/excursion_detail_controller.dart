import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/excursion.dart';
import '../../models/excursion_member.dart';
import '../../models/excursion_role.dart';
import '../../repositories/excursion_repository.dart';

class ExcursionDetailController extends ChangeNotifier {
  ExcursionDetailController(this._repository, this.excursionId);
  final ExcursionRepository _repository;
  final String excursionId;

  Excursion? excursion;
  List<ExcursionMember> members = [];
  bool isLoading = false;
  String? error;
  String? membersError;
  String? actionError;

  List<ExcursionMember> get coordinators =>
      members.where((m) => m.role == ExcursionRole.coordinator).toList();

  List<ExcursionMember> get participants =>
      members.where((m) => m.role == ExcursionRole.participant).toList();

  Future<void> load() async {
    isLoading = true;
    error = null;
    notifyListeners();

    try {
      excursion = await _repository.getById(excursionId);
    } catch (e) {
      debugPrint('EXCURSION DETAIL ERROR: $e'); // temporal
      error = e is PostgrestException
          ? 'No se encontró la excursión o ya no perteneces a ella.'
          : 'No se pudo cargar la excursión.';
      isLoading = false;
      notifyListeners();
      return;
    }

    await loadMembers();

    isLoading = false;
    notifyListeners();
  }

  Future<void> loadMembers() async {
    try {
      members = await _repository.getMembers(excursionId);
      membersError = null;
    } catch (e) {
      debugPrint('EXCURSION MEMBERS ERROR: $e'); // temporal
      membersError = 'No se pudieron cargar los miembros de la excursión.';
    }
    notifyListeners();
  }

  Future<bool> removeParticipant(String userId) async {
    actionError = null;
    var success = false;

    try {
      await _repository.removeParticipant(
        excursionId: excursionId,
        userId: userId,
      );
      success = true;
    } catch (e) {
      debugPrint('REMOVE PARTICIPANT ERROR: $e'); // temporal
      actionError = _removeMessage(e);
    }

    await loadMembers();
    return success;
  }

  String _removeMessage(Object e) {
    if (e is PostgrestException) {
      switch (e.message) {
        case 'cannot_remove_owner':
          return 'El propietario de la excursión no se puede retirar';
        case 'not_a_participant':
          return 'Esa persona ya no es participante de la excursión';
        case 'excursion_closed':
          return 'La excursión ya ha finalizado o ha sido cancelada';
        case 'Not allowed':
          return 'Solo los coordinadores pueden retirar participantes';
      }
    }
    return 'No se pudo retirar al participante.';
  }
}