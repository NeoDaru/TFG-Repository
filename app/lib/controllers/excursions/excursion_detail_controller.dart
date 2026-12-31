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

  Future<bool> removeParticipant(String userId) => _memberAction(
        () => _repository.removeParticipant(
      excursionId: excursionId,
      userId: userId,
    ),
  );

  Future<bool> promoteToCoordinator(String userId) => _memberAction(
        () => _repository.promoteToCoordinator(
      excursionId: excursionId,
      userId: userId,
    ),
  );

  Future<bool> demoteCoordinator(String userId) => _memberAction(
        () => _repository.demoteCoordinator(
      excursionId: excursionId,
      userId: userId,
    ),
  );

  Future<bool> _memberAction(Future<void> Function() action) async {
    actionError = null;
    var success = false;

    try {
      await action();
      success = true;
    } catch (e) {
      debugPrint('MEMBER ACTION ERROR: $e'); // temporal
      actionError = _actionMessage(e);
    }

    await loadMembers();
    return success;
  }

  String _actionMessage(Object e) {
    if (e is PostgrestException) {
      switch (e.message) {
        case 'cannot_remove_owner':
          return 'El propietario de la excursión no se puede retirar';
        case 'cannot_demote_owner':
          return 'Al propietario de la excursión no se le puede quitar el rol de coordinador';
        case 'cannot_demote_self':
          return 'No puedes quitarte a ti mismo el rol de coordinador';
        case 'not_a_participant':
          return 'Esa persona ya no es participante de la excursión';
        case 'not_a_coordinator':
          return 'Esa persona ya no es coordinadora de la excursión';
        case 'excursion_closed':
          return 'La excursión ya ha finalizado o ha sido cancelada';
        case 'Not allowed':
          return 'Solo los coordinadores pueden gestionar a los miembros';
      }
    }
    return 'No se pudo completar la acción.';
  }
}