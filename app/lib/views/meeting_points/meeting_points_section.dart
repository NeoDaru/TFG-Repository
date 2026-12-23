import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../core/date_format.dart';
import '../../models/meeting_point.dart';
import '../../models/schedule.dart';
import '../widgets/map_layers.dart';

enum _PointAction { addSchedule, edit, delete }

class MeetingPointsSection extends StatefulWidget {
  const MeetingPointsSection({
    super.key,
    required this.points,
    required this.schedules,
    required this.isLoading,
    required this.error,
    required this.canManage,
    required this.onAdd,
    required this.onAddSchedule,
    required this.onEdit,
    required this.onDelete,
  });

  final List<MeetingPoint> points;
  final List<Schedule> schedules;
  final bool isLoading;
  final String? error;
  final bool canManage;
  final VoidCallback onAdd;
  final void Function(MeetingPoint point) onAddSchedule;
  final void Function(MeetingPoint point) onEdit;
  final void Function(MeetingPoint point) onDelete;

  @override
  State<MeetingPointsSection> createState() => _MeetingPointsSectionState();
}

class _MeetingPointsSectionState extends State<MeetingPointsSection> {
  final _mapController = MapController();

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Widget _buildMap() {
    final points = widget.points;
    final coordinates =
    points.map((p) => LatLng(p.latitude, p.longitude)).toList();

    return SizedBox(
      height: 220,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: FlutterMap(
          key: ValueKey(
            points.map((p) => '${p.id}:${p.latitude}:${p.longitude}').join(','),
          ),
          mapController: _mapController,
          options: MapOptions(
            initialCenter: coordinates.first,
            initialZoom: 15,
            initialCameraFit: coordinates.length > 1
                ? CameraFit.coordinates(
              coordinates: coordinates,
              padding: const EdgeInsets.all(40),
              maxZoom: 16,
            )
                : null,
            interactionOptions:
            const InteractionOptions(flags: InteractiveFlag.none),
          ),
          children: [
            buildTileLayer(),
            MarkerLayer(
              markers: [
                for (final point in coordinates)
                  Marker(
                    point: point,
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
      ),
    );
  }

  Widget? _buildSubtitle(MeetingPoint point) {
    final lines = <String>[
      if (point.description.isNotEmpty) point.description,
      for (final schedule in widget.schedules)
        if (schedule.meetingPointId == point.id)
          'Horario: ${formatDateTime(schedule.scheduledAt)}'
              '${schedule.label.isEmpty ? '' : ' · ${schedule.label}'}',
    ];
    return lines.isEmpty ? null : Text(lines.join('\n'));
  }

  Widget? _buildMenu(MeetingPoint point) {
    if (!widget.canManage) return null;

    return PopupMenuButton<_PointAction>(
      tooltip: 'Opciones',
      onSelected: (action) {
        switch (action) {
          case _PointAction.addSchedule:
            widget.onAddSchedule(point);
          case _PointAction.edit:
            widget.onEdit(point);
          case _PointAction.delete:
            widget.onDelete(point);
        }
      },
      itemBuilder: (context) => const [
        PopupMenuItem(
          value: _PointAction.addSchedule,
          child: Text('Añadir horario'),
        ),
        PopupMenuItem(value: _PointAction.edit, child: Text('Editar')),
        PopupMenuItem(value: _PointAction.delete, child: Text('Eliminar')),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final points = widget.points;

    if (widget.isLoading && points.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.error != null)
          Text(
            widget.error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          )
        else if (points.isEmpty)
          Text(
            widget.canManage
                ? 'Todavía no hay puntos de encuentro. Añade el primero.'
                : 'Todavía no hay puntos de encuentro definidos.',
          )
        else ...[
            _buildMap(),
            const SizedBox(height: 8),
            for (final point in points)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: const Icon(Icons.place),
                title: Text(point.name),
                subtitle: _buildSubtitle(point),
                trailing: _buildMenu(point),
                onTap: () => _mapController.move(
                  LatLng(point.latitude, point.longitude),
                  16,
                ),
              ),
          ],
        if (widget.canManage) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: widget.onAdd,
            icon: const Icon(Icons.add_location_alt),
            label: const Text('Añadir punto de encuentro'),
          ),
        ],
      ],
    );
  }
}