import 'package:flutter/foundation.dart';
import '../../models/meeting_point.dart';
import '../../repositories/meeting_point_repository.dart';

class MeetingPointListController extends ChangeNotifier {
  MeetingPointListController(this._repository, this.excursionId);
  final MeetingPointRepository _repository;
  final String excursionId;

  List<MeetingPoint> points = [];
  bool isLoading = false;
  String? error;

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
}