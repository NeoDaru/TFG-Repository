import 'package:latlong2/latlong.dart';

class MapConfig {
  static const tileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  static const userAgentPackageName = 'com.sergiorodriguezgil.tfg_app';

  static const defaultCenter = LatLng(40.4168, -3.7038); // Madrid
  static const defaultZoom = 12.0;
}