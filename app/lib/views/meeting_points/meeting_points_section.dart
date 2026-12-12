import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../models/meeting_point.dart';
import '../widgets/map_layers.dart';

class MeetingPointsSection extends StatefulWidget {
  const MeetingPointsSection({
    super.key,
    required this.points,
    required this.isLoading,
    required this.error,
    required this.canAdd,
    required this.onAdd,
  });

  final List<MeetingPoint> points;
  final bool isLoading;
  final String? error;
  final bool canAdd;
  final VoidCallback onAdd;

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
          key: ValueKey(points.map((p) => p.id).join(',')),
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
            widget.canAdd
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
                subtitle:
                point.description.isEmpty ? null : Text(point.description),
                onTap: () => _mapController.move(
                  LatLng(point.latitude, point.longitude),
                  16,
                ),
              ),
          ],
        if (widget.canAdd) ...[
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