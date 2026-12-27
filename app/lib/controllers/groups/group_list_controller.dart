import 'package:flutter/foundation.dart';
import '../../models/excursion_group.dart';
import '../../repositories/group_repository.dart';

class GroupListController extends ChangeNotifier {
  GroupListController(this._repository, this.excursionId);
  final GroupRepository _repository;
  final String excursionId;

  List<ExcursionGroup> groups = [];
  bool isLoading = false;
  String? error;

  Future<void> load() async {
    isLoading = true;
    error = null;
    notifyListeners();

    try {
      groups = await _repository.getByExcursion(excursionId);
    } catch (e) {
      debugPrint('GROUPS ERROR: $e'); // temporal
      error = 'No se pudieron cargar los grupos.';
    }

    isLoading = false;
    notifyListeners();
  }
}