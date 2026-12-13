import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/meeting_point.dart';
import '../../repositories/meeting_point_repository.dart';
import '../../services/location_service.dart';

class MeetingPointFormController extends ChangeNotifier {
  MeetingPointFormController(
      this._repository,
      this._location,
      this.excursionId, {
        this.point,
      }) {
    latitude = point?.latitude;
    longitude = point?.longitude;
  }

  final MeetingPointRepository _repository;
  final LocationService _location;
  final String excursionId;
  final MeetingPoint? point;

  double? latitude;
  double? longitude;
  bool isLocating = false;
  bool isSaving = false;
  String? error;

  bool get isEditing => point != null;
  bool get hasLocation => latitude != null && longitude != null;

  void selectLocation(double lat, double lng) {
    latitude = lat;
    longitude = lng;
    error = null;
    notifyListeners();
  }

  Future<bool> useCurrentLocation() async {
    isLocating = true;
    error = null;
    notifyListeners();

    var success = false;
    try {
      final position = await _location.getCurrentPosition();
      latitude = position.latitude;
      longitude = position.longitude;
      success = true;
    } on LocationException catch (e) {
      error = _locationMessage(e.failure);
    } catch (_) {
      error = _locationMessage(LocationFailure.unavailable);
    }

    isLocating = false;
    notifyListeners();
    return success;
  }

  Future<bool> save({required String name, required String description}) async {
    if (!hasLocation) {
      error = 'Toca el mapa para elegir la ubicación o usa tu posición actual';
      notifyListeners();
      return false;
    }

    isSaving = true;
    error = null;
    notifyListeners();

    var success = false;
    try {
      if (isEditing) {
        await _repository.update(
          id: point!.id,
          name: name,
          description: description,
          latitude: latitude!,
          longitude: longitude!,
        );
      } else {
        await _repository.create(
          excursionId: excursionId,
          name: name,
          description: description,
          latitude: latitude!,
          longitude: longitude!,
        );
      }
      success = true;
    } catch (e) {
      debugPrint('SAVE MEETING POINT ERROR: $e'); // temporal
      error = _saveMessage(e);
    }

    isSaving = false;
    notifyListeners();
    return success;
  }

  String _locationMessage(LocationFailure failure) {
    switch (failure) {
      case LocationFailure.serviceDisabled:
        return 'La ubicación del dispositivo está desactivada. '
            'Actívala e inténtalo de nuevo.';
      case LocationFailure.permissionDenied:
        return 'Se necesita el permiso de ubicación para usar tu posición actual.';
      case LocationFailure.permissionDeniedForever:
        return 'El permiso de ubicación está bloqueado. '
            'Actívalo en los ajustes de la aplicación.';
      case LocationFailure.unavailable:
        return 'No se pudo obtener tu ubicación. Inténtalo de nuevo.';
    }
  }

  String _saveMessage(Object e) {
    if (e is PostgrestException) {
      switch (e.message) {
        case 'excursion_closed':
          return 'Esta excursión ya ha finalizado o ha sido cancelada';
        case 'Not allowed':
          return 'No tienes permiso para gestionar este punto de encuentro';
        case 'invalid_location':
          return 'La ubicación elegida no es válida';
      }
    }
    return 'No se pudo guardar el punto.';
  }
}