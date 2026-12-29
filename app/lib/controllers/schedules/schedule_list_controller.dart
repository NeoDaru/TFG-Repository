import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/schedule.dart';
import '../../repositories/schedule_repository.dart';

class ScheduleListController extends ChangeNotifier {
  ScheduleListController(this._repository, this.excursionId);
  final ScheduleRepository _repository;
  final String excursionId;

  List<Schedule> schedules = [];
  bool isLoading = false;
  String? error;
  String? actionError;

  Future<void> load() async {
    isLoading = true;
    error = null;
    notifyListeners();

    try {
      schedules = await _repository.getByExcursion(excursionId);
    } catch (e) {
      debugPrint('SCHEDULES ERROR: $e'); // temporal
      error = 'No se pudieron cargar los horarios.';
    }

    isLoading = false;
    notifyListeners();
  }

  Future<bool> delete(String scheduleId) async {
    actionError = null;
    var success = false;

    try {
      await _repository.delete(scheduleId);
      success = true;
    } catch (e) {
      debugPrint('DELETE SCHEDULE ERROR: $e'); // temporal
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
        return 'No se pudo eliminar: el horario ya no existe o no tienes permiso';
      }
    }
    return 'No se pudo eliminar el horario.';
  }
}