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

    try {
      members = await _repository.getMembers(excursionId);
      membersError = null;
    } catch (e) {
      debugPrint('EXCURSION MEMBERS ERROR: $e'); // temporal
      membersError = 'No se pudieron cargar los miembros de la excursión.';
    }

    isLoading = false;
    notifyListeners();
  }
}