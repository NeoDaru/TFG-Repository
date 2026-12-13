import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import '../../controllers/meeting_points/meeting_point_form_controller.dart';
import '../../core/map_config.dart';
import '../../core/validators.dart';
import '../../models/meeting_point.dart';
import '../../repositories/meeting_point_repository.dart';
import '../../services/location_service.dart';
import '../widgets/map_layers.dart';

class MeetingPointFormPage extends StatefulWidget {
  const MeetingPointFormPage({
    super.key,
    required this.excursionId,
    this.point,
  });

  final String excursionId;
  final MeetingPoint? point;

  @override
  State<MeetingPointFormPage> createState() => _MeetingPointFormPageState();
}

class _MeetingPointFormPageState extends State<MeetingPointFormPage> {
  late final MeetingPointFormController _controller;
  final _mapController = MapController();
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _description;

  @override
  void initState() {
    super.initState();
    _controller = MeetingPointFormController(
      MeetingPointRepository(),
      LocationService(),
      widget.excursionId,
      point: widget.point,
    );
    _name = TextEditingController(text: widget.point?.name);
    _description = TextEditingController(text: widget.point?.description);
  }

  @override
  void dispose() {
    _controller.dispose();
    _mapController.dispose();
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _useMyLocation() async {
    final found = await _controller.useCurrentLocation();
    if (found && mounted) {
      _mapController.move(
        LatLng(_controller.latitude!, _controller.longitude!),
        17,
      );
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final saved = await _controller.save(
      name: _name.text.trim(),
      description: _description.text.trim(),
    );
    if (saved && mounted) context.pop(true);
  }

  Widget _buildMap() {
    final point = widget.point;
    final center = point != null
        ? LatLng(point.latitude, point.longitude)
        : MapConfig.defaultCenter;
    final zoom = point != null ? 16.0 : MapConfig.defaultZoom;

    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: center,
            initialZoom: zoom,
            onTap: (tapPosition, tapped) =>
                _controller.selectLocation(tapped.latitude, tapped.longitude),
          ),
          children: [
            buildTileLayer(),
            if (_controller.hasLocation)
              MarkerLayer(
                markers: [
                  Marker(
                    point: LatLng(_controller.latitude!, _controller.longitude!),
                    width: 40,
                    height: 40,
                    alignment: Alignment.topCenter,
                    child: const Icon(
                      Icons.location_on,
                      size: 40,
                      color: Colors.red,
                    ),
                  ),
                ],
              ),
            buildMapAttribution(),
          ],
        ),
        if (!_controller.hasLocation)
          const Positioned(
            top: 8,
            left: 8,
            right: 8,
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(8),
                child: Text(
                  'Toca el mapa para elegir la ubicación del punto',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        Positioned(
          right: 12,
          bottom: 40,
          child: FloatingActionButton.small(
            heroTag: 'my-location',
            tooltip: 'Usar mi ubicación actual',
            onPressed: _controller.isLocating ? null : _useMyLocation,
            child: _controller.isLocating
                ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
                : const Icon(Icons.my_location),
          ),
        ),
      ],
    );
  }

  Widget _buildForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Nombre del punto'),
              textCapitalization: TextCapitalization.sentences,
              maxLength: 100,
              validator: Validators.meetingPointName,
            ),
            TextFormField(
              controller: _description,
              decoration: const InputDecoration(
                labelText: 'Descripción (opcional)',
                hintText: 'Por ejemplo: junto a la fuente, frente a la estación',
              ),
              textCapitalization: TextCapitalization.sentences,
              maxLines: 2,
              maxLength: 300,
            ),
            Text(
              _controller.hasLocation
                  ? 'Ubicación: ${_controller.latitude!.toStringAsFixed(5)}, '
                  '${_controller.longitude!.toStringAsFixed(5)}'
                  : 'Todavía no has elegido una ubicación',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            if (_controller.error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  _controller.error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _controller.isSaving ? null : _save,
                child: _controller.isSaving
                    ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                    : Text(
                  _controller.isEditing
                      ? 'Guardar cambios'
                      : 'Guardar punto de encuentro',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _controller.isEditing
              ? 'Editar punto de encuentro'
              : 'Nuevo punto de encuentro',
        ),
      ),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) => Column(
          children: [
            Expanded(flex: 5, child: _buildMap()),
            Expanded(flex: 6, child: _buildForm()),
          ],
        ),
      ),
    );
  }
}