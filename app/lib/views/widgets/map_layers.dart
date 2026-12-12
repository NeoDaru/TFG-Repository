import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/map_config.dart';

TileLayer buildTileLayer() => TileLayer(
  urlTemplate: MapConfig.tileUrl,
  userAgentPackageName: MapConfig.userAgentPackageName,
);

ExpandableAttributionLayer buildMapAttribution() => ExpandableAttributionLayer(
  expandedBuilder: (context) => const _OpenStreetMapAttribution(),
);

class _OpenStreetMapAttribution extends StatefulWidget {
  const _OpenStreetMapAttribution();

  @override
  State<_OpenStreetMapAttribution> createState() =>
      _OpenStreetMapAttributionState();
}

class _OpenStreetMapAttributionState extends State<_OpenStreetMapAttribution> {
  late final TapGestureRecognizer _tapRecognizer = TapGestureRecognizer()
    ..onTap = () => launchUrl(
      Uri.parse('https://openstreetmap.org/copyright'),
      mode: LaunchMode.externalApplication,
    );

  @override
  void dispose() {
    _tapRecognizer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        text: 'OpenStreetMap contributors',
        style: const TextStyle(
          fontSize: 12,
          color: Color(0xFF0078A8),
          decoration: TextDecoration.underline,
        ),
        recognizer: _tapRecognizer,
      ),
    );
  }
}