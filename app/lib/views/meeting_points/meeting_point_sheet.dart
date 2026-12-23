import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../models/meeting_point.dart';
import '../widgets/map_layers.dart';

Future<void> showMeetingPointSheet(BuildContext context, MeetingPoint point) {
  final position = LatLng(point.latitude, point.longitude);

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(point.name, style: Theme.of(context).textTheme.titleLarge),
            if (point.description.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(point.description),
            ],
            const SizedBox(height: 12),
            SizedBox(
              height: 200,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: position,
                    initialZoom: 16,
                    interactionOptions:
                    const InteractionOptions(flags: InteractiveFlag.none),
                  ),
                  children: [
                    buildTileLayer(),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: position,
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
            ),
          ],
        ),
      ),
    ),
  );
}