import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../repositories/schedule_repository.dart';

class ScheduleFormController extends ChangeNotifier {
  ScheduleFormController(this._repository);
  final ScheduleRepository _repository;

  bool isSaving = false;
  String? error;

  Future<bool> create({
    required String meetingPointId,
    required DateTime scheduledAt,
    required String label,
  }) async {
    isSaving = true;
    error = null;
    notifyListeners();

    var success = false;
    try {
      await _repository.create(
        meetingPointId: meetingPointId,
        scheduledAt: scheduledAt,
        label: label,
      );
      success = true;
    } catch (e) {
      debugPrint('CREATE SCHEDULE ERROR: $e'); // temporal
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
          return 'No tienes permiso para añadir horarios a este punto';
        case 'invalid_time':
          return 'La fecha y la hora no son válidas';
      }
    }
    return 'No se pudo guardar el horario.';
  }
}