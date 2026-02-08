import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import '../providers/report_provider.dart';

class HeatmapScreen extends StatefulWidget {
  const HeatmapScreen({super.key});

  @override
  State<HeatmapScreen> createState() => _HeatmapScreenState();
}

class _HeatmapScreenState extends State<HeatmapScreen> {
  final Set<TileOverlay> _tileOverlays = {};

  // Default location (Thrissur)
  static const CameraPosition _kGooglePlex = CameraPosition(
    target: LatLng(10.530345, 76.214729),
    zoom: 13.0,
  );

  @override
  void initState() {
    super.initState();
    // Fetch reports when screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ReportProvider>().refreshReports();
    });
  }

  /// Generate heatmap layer
  void _updateHeatmap(List<Report> reports) {
    // Note: The google_maps_flutter package's standard public version does not always expose
    // a pure "Heatmap" layer widget easily like JS API.
    // However, recent versions added WeightedLatLng support.
    // If the installed version supports the `heatmaps` parameter in GoogleMap, we use that.
    // Based on the user requesting "weather forecast" style, we will attempt to use the
    // native Heatmap layer if available or fall back to a high-density circle approach/tile overlay.
    // Since we can't guarantee the exact package version capabilities here without running,
    // and `Heatmap` class was seen in search, we will try to use the `heatmaps` parameter.

    // IMPORTANT: If this fails to compile because 'Heatmap' is not found,
    // we would need to switch to a package like `google_maps_flutter_heatmap`.
    // But assuming the standard Google Maps SDK which now supports this:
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Crime Risk Heatmap'),
        elevation: 2,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              context.read<ReportProvider>().refreshReports();
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          GoogleMap(
            mapType: MapType.normal,
            initialCameraPosition: _kGooglePlex,
            circles: circles,
            polygons: polygons,
            myLocationEnabled: true,
            myLocationButtonEnabled: true,
            zoomControlsEnabled: false,
          ),
          // Legend
          Positioned(
            bottom: 24,
            left: 16,
            right: 16,
            child: Center(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 320),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.95),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.15),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Risk Level',
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: Colors.grey[800],
                              ),
                        ),
                        Text(
                          'High Activity',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: Colors.red[700],
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      height: 14,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(7),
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
                    const SizedBox(height: 6),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Safe',
                          style: TextStyle(fontSize: 10, color: Colors.blue),
                        ),
                        Text(
                          'Low',
                          style: TextStyle(fontSize: 10, color: Colors.green),
                        ),
                        Text(
                          'Moderate',
                          style: TextStyle(fontSize: 10, color: Colors.orange),
                        ),
                        Text(
                          'Severe',
                          style: TextStyle(fontSize: 10, color: Colors.red),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
