import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/meeting_point.dart';
import '../../repositories/meeting_point_repository.dart';

class MeetingPointListController extends ChangeNotifier {
  MeetingPointListController(this._repository, this.excursionId);
  final MeetingPointRepository _repository;
  final String excursionId;

  List<MeetingPoint> points = [];
  bool isLoading = false;
  String? error;
  String? actionError;

  Future<void> load() async {
    isLoading = true;
    error = null;
    notifyListeners();

    try {
      points = await _repository.getByExcursion(excursionId);
    } catch (e) {
      debugPrint('MEETING POINTS ERROR: $e'); // temporal
      error = 'No se pudieron cargar los puntos de encuentro.';
    }

    isLoading = false;
    notifyListeners();
  }

  Future<bool> delete(String pointId) async {
    actionError = null;
    var success = false;

    try {
      await _repository.delete(pointId);
      success = true;
    } catch (e) {
      debugPrint('DELETE MEETING POINT ERROR: $e'); // temporal
      actionError = _deleteMessage(e);
    }

    await load();
    return success;
  }

  String _deleteMessage(Object e) {
    if (e is PostgrestException) {
      if (e.message == 'excursion_closed') {
        return 'La excursión ya ha finalizado o ha sido cancelada';
      }
      if (e.message == 'Not allowed') {
        return 'No se pudo eliminar: el punto ya no existe o no tienes permiso';
      }
    }
    return 'No se pudo eliminar el punto.';
  }
}