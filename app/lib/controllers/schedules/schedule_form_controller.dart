import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/schedule.dart';
import '../../repositories/schedule_repository.dart';

class ScheduleFormController extends ChangeNotifier {
  ScheduleFormController(this._repository, {this.schedule});
  final ScheduleRepository _repository;
  final Schedule? schedule;

  bool isSaving = false;
  String? error;

  bool get isEditing => schedule != null;

  Future<bool> save({
    required String meetingPointId,
    required DateTime scheduledAt,
    required String label,
  }) async {
    isSaving = true;
    error = null;
    notifyListeners();

    var success = false;
    try {
      if (isEditing) {
        await _repository.update(
          id: schedule!.id,
          meetingPointId: meetingPointId,
          scheduledAt: scheduledAt,
          label: label,
        );
      } else {
        await _repository.create(
          meetingPointId: meetingPointId,
          scheduledAt: scheduledAt,
          label: label,
        );
      }
      success = true;
    } catch (e) {
      debugPrint('SAVE SCHEDULE ERROR: $e'); // temporal
      error = _messageFor(e);
    }

    isSaving = false;
    notifyListeners();
    return success;
  }

  String _messageFor(Object e) {
    if (e is PostgrestException) {
      switch (e.message) {
        case 'duplicate_schedule':
          return 'Ese punto ya tiene un horario a esa fecha y hora';
        case 'excursion_closed':
          return 'Esta excursión ya ha finalizado o ha sido cancelada';
        case 'Not allowed':
          return 'No tienes permiso para gestionar este horario';
        case 'invalid_time':
          return 'La fecha y la hora no son válidas';
        case 'invalid_meeting_point':
          return 'El punto de encuentro elegido no es válido';
      }
    }
    return 'No se pudo guardar el horario.';
  }
}