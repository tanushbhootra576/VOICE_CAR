import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/robot_provider.dart';
import '../theme/app_theme.dart';

class MapViewer extends StatelessWidget {
  const MapViewer({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RobotProvider>();
    final position = provider.currentLocation;
    final status = provider.currentSafetyStatus;

    if (position == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: AppTheme.neonBlue),
            const SizedBox(height: 16),
            const Text(
              "Acquiring GPS Signal...",
              style: TextStyle(color: Colors.white70),
            ),
          ],
        ),
      );
    }

    final latLng = LatLng(position.latitude, position.longitude);

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.backgroundDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.neonBlue.withValues(alpha: 0.3)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          FlutterMap(
            options: MapOptions(
              initialCenter: latLng,
              initialZoom: 16.0,
              interactionOptions: const InteractionOptions(flags: InteractiveFlag.all),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.smart_rescue_app.smart_bot',
              ),
              RichAttributionWidget(
                attributions: [
                  TextSourceAttribution(
                    'OpenStreetMap',
                    onTap: () => launchUrl(Uri.parse('https://openstreetmap.org/copyright')),
                  ),
                ],
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: latLng,
                    width: 100,
                    height: 100,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: AppTheme.glowDecoration(
                            color: status == SafetyStatus.danger ? AppTheme.dangerRed : AppTheme.neonBlue,
                          ),
                          child: const Text('BOT', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 10)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          Positioned(
            top: 8,
            right: 8,
            child: Material(
              color: Colors.transparent,
              child: IconButton(
                icon: const Icon(Icons.open_in_new),
                color: AppTheme.neonBlue,
                style: IconButton.styleFrom(
                  backgroundColor: AppTheme.backgroundDark.withValues(alpha: 0.8),
                ),
                onPressed: () => provider.openInGoogleMaps(),
                tooltip: 'Open in Google Maps',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
