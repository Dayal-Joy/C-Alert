import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

/// HeatmapScreen - Displays crime hotspot heatmap visualization
/// 
/// Features:
/// - Interactive Google Map with heatmap overlay
/// - Crime density visualization using color gradients
/// - Toggle heatmap on/off
/// - Zoom controls
/// - Crime incident markers
/// - Location-based filtering
/// - Real-time data updates capability
class HeatmapScreen extends StatefulWidget {
  const HeatmapScreen({Key? key}) : super(key: key);

  @override
  State<HeatmapScreen> createState() => _HeatmapScreenState();
}

class _HeatmapScreenState extends State<HeatmapScreen> {
  late GoogleMapController _mapController;
  bool _showHeatmap = true;
  bool _isLoading = true;

  // Sample crime data points (latitude, longitude, intensity)
  final List<CrimeDataPoint> _crimeDataPoints = [
    CrimeDataPoint(lat: 37.7749, lng: -122.4194, intensity: 0.9, count: 15),
    CrimeDataPoint(lat: 37.7650, lng: -122.4185, intensity: 0.85, count: 12),
    CrimeDataPoint(lat: 37.7850, lng: -122.4100, intensity: 0.7, count: 8),
    CrimeDataPoint(lat: 37.7900, lng: -122.4250, intensity: 0.6, count: 5),
    CrimeDataPoint(lat: 37.7600, lng: -122.4300, intensity: 0.5, count: 3),
    CrimeDataPoint(lat: 37.7500, lng: -122.4000, intensity: 0.4, count: 2),
    CrimeDataPoint(lat: 37.8000, lng: -122.4400, intensity: 0.75, count: 10),
    CrimeDataPoint(lat: 37.7550, lng: -122.4050, intensity: 0.65, count: 6),
  ];

  @override
  void initState() {
    super.initState();
    // Simulate data loading
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    });
  }

  /// Generate heatmap circles based on crime data
  Set<Circle> _generateHeatmapCircles() {
    if (!_showHeatmap) return {};

    return _crimeDataPoints.map((point) {
      return Circle(
        circleId: CircleId('crime_${point.lat}_${point.lng}'),
        center: LatLng(point.lat, point.lng),
        radius: 500 + (point.intensity * 500), // Radius based on intensity
        fillColor: _getHeatmapColor(point.intensity),
        strokeColor: _getHeatmapColor(point.intensity).withOpacity(0.7),
        strokeWidth: 2,
        visible: _showHeatmap,
      );
    }).toSet();
  }

  /// Get color based on crime intensity (red for high, green for low)
  Color _getHeatmapColor(double intensity) {
    if (intensity >= 0.8) {
      return Colors.red.withOpacity(0.6); // High crime density
    } else if (intensity >= 0.6) {
      return Colors.orange.withOpacity(0.5); // Medium crime density
    } else if (intensity >= 0.4) {
      return Colors.yellow.withOpacity(0.4); // Low-medium crime density
    } else {
      return Colors.green.withOpacity(0.3); // Low crime density
    }
  }

  /// Generate markers for individual crime incidents
  Set<Marker> _generateMarkers() {
    return _crimeDataPoints.map((point) {
      return Marker(
        markerId: MarkerId('marker_${point.lat}_${point.lng}'),
        position: LatLng(point.lat, point.lng),
        infoWindow: InfoWindow(
          title: 'Crime Hotspot',
          snippet: '${point.count} incidents reported',
        ),
        icon: _getMarkerIcon(point.intensity),
      );
    }).toSet();
  }

  /// Get marker icon color based on intensity
  BitmapDescriptor _getMarkerIcon(double intensity) {
    if (intensity >= 0.8) {
      return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed);
    } else if (intensity >= 0.6) {
      return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange);
    } else if (intensity >= 0.4) {
      return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueYellow);
    } else {
      return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen);
    }
  }

  /// Open crime statistics dialog
  void _showCrimeStats() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Crime Statistics'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildStatItem('Total Incidents', '${_crimeDataPoints.fold<int>(0, (sum, p) => sum + p.count)} reports'),
              _buildStatItem('Hotspots', '${_crimeDataPoints.length} areas'),
              _buildStatItem('High Risk Areas', '${_crimeDataPoints.where((p) => p.intensity >= 0.8).length} zones'),
              const Divider(height: 16),
              const Text('Hotspot Intensity Levels:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              _buildLegendItem('🔴 High (0.8+)', Colors.red),
              _buildLegendItem('🟠 Medium-High (0.6-0.8)', Colors.orange),
              _buildLegendItem('🟡 Medium (0.4-0.6)', Colors.yellow),
              _buildLegendItem('🟢 Low (< 0.4)', Colors.green),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  /// Build statistics item
  Widget _buildStatItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
          Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  /// Build legend item
  Widget _buildLegendItem(String label, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: color.withOpacity(0.6),
              shape: BoxShape.circle,
              border: Border.all(color: color),
            ),
          ),
          const SizedBox(width: 12),
          Text(label),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Crime Hotspot Heatmap'),
        backgroundColor: colors.primary,
        elevation: 4,
        actions: [
          Tooltip(
            message: 'Crime Statistics',
            child: IconButton(
              icon: const Icon(Icons.bar_chart),
              onPressed: _showCrimeStats,
            ),
          ),
        ],
      ),
      body: _isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: colors.primary),
                  const SizedBox(height: 16),
                  const Text('Loading crime data...'),
                ],
              ),
            )
          : Stack(
              children: [
                // Google Map
                GoogleMap(
                  onMapCreated: (controller) => _mapController = controller,
                  initialCameraPosition: const CameraPosition(
                    target: LatLng(37.7749, -122.4194), // San Francisco
                    zoom: 12,
                  ),
                  circles: _generateHeatmapCircles(),
                  markers: _generateMarkers(),
                  zoomControlsEnabled: true,
                  myLocationButtonEnabled: true,
                  compassEnabled: true,
                ),
                // Legend
                Positioned(
                  bottom: 16,
                  left: 16,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Intensity',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                        const SizedBox(height: 8),
                        _buildLegendItem('High', Colors.red),
                        _buildLegendItem('Medium', Colors.orange),
                        _buildLegendItem('Low', Colors.green),
                      ],
                    ),
                  ),
                ),
                // Heatmap Toggle Button
                Positioned(
                  top: 16,
                  right: 16,
                  child: FloatingActionButton.extended(
                    onPressed: () => setState(() => _showHeatmap = !_showHeatmap),
                    label: Text(_showHeatmap ? 'Hide Heatmap' : 'Show Heatmap'),
                    icon: Icon(_showHeatmap ? Icons.visibility_off : Icons.visibility),
                    backgroundColor: _showHeatmap ? colors.primary : colors.secondary,
                  ),
                ),
              ],
            ),
    );
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }
}

/// Model for crime data point
class CrimeDataPoint {
  final double lat;
  final double lng;
  final double intensity; // 0.0 to 1.0
  final int count; // Number of incidents

  CrimeDataPoint({
    required this.lat,
    required this.lng,
    required this.intensity,
    required this.count,
  });
}
