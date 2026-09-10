import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../l10n/app_localizations.dart';

/// Lets the user pick any point on the map, instead of being locked to
/// their current GPS location. Uses the common "map moves, pin stays
/// fixed in the center of the screen" pattern (like Google Maps' own
/// location picker) rather than placing a draggable marker — panning
/// the map is more reliable on a touchscreen than dragging a small pin
/// precisely.
class LocationPickerScreen extends StatefulWidget {
  final LatLng initialCenter;

  const LocationPickerScreen({super.key, required this.initialCenter});

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  late final MapController _mapController;
  late LatLng _selectedCenter;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _selectedCenter = widget.initialCenter;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.pickLocation)),
      body: Stack(
        alignment: Alignment.center,
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: widget.initialCenter,
              initialZoom: 16,
              // Keep _selectedCenter in sync with whatever point is
              // currently under the fixed center pin as the user pans.
              onPositionChanged: (camera, hasGesture) {
                _selectedCenter = camera.center;
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.hsg_app',
                keepBuffer: 1,
              ),
            ],
          ),
          // Fixed pin in the exact center of the screen — the map moves
          // underneath it, not the other way around.
          const IgnorePointer(
            child: Padding(
              padding: EdgeInsets.only(bottom: 40),
              child: Icon(
                Icons.location_on,
                size: 48,
                color: Color(0xFF1565C0),
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: SizedBox(
              height: 54,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(_selectedCenter),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1565C0),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  l10n.confirmLocation,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
