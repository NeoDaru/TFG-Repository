import 'package:flutter/foundation.dart';
import '../../models/schedule.dart';
import '../../repositories/schedule_repository.dart';

class ScheduleListController extends ChangeNotifier {
  ScheduleListController(this._repository, this.excursionId);
  final ScheduleRepository _repository;
  final String excursionId;

  List<Schedule> schedules = [];
  bool isLoading = false;
  String? error;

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
}