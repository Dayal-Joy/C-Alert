import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../providers/report_provider.dart';

/// Embedded Heatmap Widget for use in other screens (e.g. HomeScreen)
class HeatmapWidget extends StatefulWidget {
  final double height;
  const HeatmapWidget({super.key, this.height = 300});

  @override
  State<HeatmapWidget> createState() => _HeatmapWidgetState();
}

class _HeatmapWidgetState extends State<HeatmapWidget> {
  // Default location (Thrissur)
  static const CameraPosition _kGooglePlex = CameraPosition(
    target: LatLng(10.530345, 76.214729),
    zoom: 13.0,
  );

  @override
  void initState() {
    super.initState();
    // Fetch reports when widget loads (if not already fetched)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ReportProvider>().refreshReports();
    });
  }

  // Helper to interpolate colors (Base Colors)
  Color _getWeightedColor(int count) {
    if (count == 0) return Colors.lightBlue;
    if (count <= 2) return Colors.green;
    if (count <= 5) return Colors.yellow;
    if (count <= 10) return Colors.orange;
    return Colors.red;
  }

  // Helper to get weighted radius (City Scale)
  double _getWeightedRadius(int count) {
    // Base radius 8000m (~8km) + growth based on count
    return 8000.0 + (count * 1000.0).clamp(0, 15000);
  }

  @override
  Widget build(BuildContext context) {
    final reports = context.watch<ReportProvider>().reports;

    // Manual Heatmap Generation using Dense Circles
    final Set<Circle> circles = {};
    final Set<Polygon> polygons = {};

    // 0. Base Blue Layer (India Region)
    polygons.add(
      Polygon(
        polygonId: const PolygonId('india_base'),
        points: const [
          LatLng(37.0000, 68.0000), // North West (Kashmir region)
          LatLng(37.0000, 98.0000), // North East (Arunachal)
          LatLng(6.0000, 98.0000), // South East (Andaman side)
          LatLng(6.0000, 68.0000), // South West (Lakshadweep/Gujarat)
        ],
        fillColor: Colors.lightBlue.withOpacity(0.15), // Light blue for "safe"
        strokeColor: Colors.blue.withOpacity(0.2),
        strokeWidth: 0,
        consumeTapEvents: false,
      ),
    );

    if (reports.isNotEmpty) {
      final Map<String, int> densityMap = {};
      final Map<String, LatLng> locationMap = {};

      // 1. Cluster Grid (City Level)
      for (var r in reports) {
        // Round to 1 decimal place (~11km)
        final key =
            '${r.latitude.toStringAsFixed(1)}_${r.longitude.toStringAsFixed(1)}';
        densityMap[key] = (densityMap[key] ?? 0) + 1;
        if (!locationMap.containsKey(key)) {
          locationMap[key] = LatLng(r.latitude, r.longitude);
        }
      }

      // 2. Generate "Cloud-like" Gradient Blobs
      densityMap.forEach((key, count) {
        final center = locationMap[key]!;
        final baseColor = _getWeightedColor(count);
        final baseRadius = _getWeightedRadius(count);

        // create 3 concentric circles to simulate a radial gradient (Cloud/Glow effect)

        // Outer Layer (Faint glow)
        circles.add(
          Circle(
            circleId: CircleId('hm_${key}_outer'),
            center: center,
            radius: baseRadius * 1.3,
            fillColor: baseColor.withOpacity(0.15), // Very transparent
            strokeWidth: 0,
            consumeTapEvents: false,
          ),
        );

        // Middle Layer (Soft core)
        circles.add(
          Circle(
            circleId: CircleId('hm_${key}_mid'),
            center: center,
            radius: baseRadius * 0.8,
            fillColor: baseColor.withOpacity(0.3),
            strokeWidth: 0,
            consumeTapEvents: false,
          ),
        );

        // Inner Layer (Intense center)
        circles.add(
          Circle(
            circleId: CircleId('hm_${key}_inner'),
            center: center,
            radius: baseRadius * 0.4,
            fillColor: baseColor.withOpacity(0.5),
            strokeWidth: 0,
            consumeTapEvents: false,
          ),
        );
      });
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Map Container
        Container(
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.withOpacity(0.2)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: GoogleMap(
              mapType: MapType.normal,
              initialCameraPosition: _kGooglePlex,
              circles: circles,
              polygons: polygons,
              myLocationEnabled: true,
              myLocationButtonEnabled: true,
              zoomControlsEnabled: true,
              scrollGesturesEnabled: true,
              zoomGesturesEnabled: true,
              tiltGesturesEnabled: true,
              rotateGesturesEnabled: true,
              gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
                Factory<OneSequenceGestureRecognizer>(
                  () => EagerGestureRecognizer(),
                ),
              },
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Legend Below Map
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Risk Level',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[800],
                    ),
                  ),
                  // Gradient Bar
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12.0),
                      child: Container(
                        height: 8,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          gradient: const LinearGradient(
                            colors: [
                              Colors.lightBlue,
                              Colors.green,
                              Colors.yellow,
                              Colors.orange,
                              Colors.red,
                            ],
                            stops: [0.0, 0.2, 0.5, 0.8, 1.0],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Safe',
                    style: TextStyle(fontSize: 10, color: Colors.blue),
                  ),
                  Text(
                    'Severe',
                    style: TextStyle(fontSize: 10, color: Colors.red),
                  ),
                ],
              ),
              const Divider(height: 20),
              GestureDetector(
                onTap: () {
                  // Go back to the choice screen
                  context.go('/');
                },
                child: Text(
                  'Change role',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    decoration: TextDecoration.underline,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
