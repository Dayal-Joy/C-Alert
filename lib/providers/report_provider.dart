import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../services/db_service.dart';

/// Report model for managing submitted reports
class Report {
  final String id;
  final String description;
  final String imagePath;
  final DateTime timestamp;
  final double latitude;
  final double longitude;
  final double? authenticityScore;
  final bool isAnonymous;
  final String status; // pending, verified, closed

  Report({
    required this.id,
    required this.description,
    required this.imagePath,
    required this.timestamp,
    required this.latitude,
    required this.longitude,
    this.authenticityScore,
    this.isAnonymous = false,
    this.status = 'pending',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'description': description,
      'imagePath': imagePath,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'latitude': latitude,
      'longitude': longitude,
      'authenticityScore': authenticityScore,
      'isAnonymous': isAnonymous ? 1 : 0,
      'status': status,
    };
  }

  factory Report.fromMap(Map<String, dynamic> m) {
    return Report(
      id: m['id'] as String,
      description: m['description'] as String? ?? '',
      imagePath: m['imagePath'] as String? ?? '',
      timestamp: DateTime.fromMillisecondsSinceEpoch(m['timestamp'] as int),
      latitude: (m['latitude'] as num).toDouble(),
      longitude: (m['longitude'] as num).toDouble(),
      authenticityScore: m['authenticityScore'] != null ? (m['authenticityScore'] as num).toDouble() : null,
      isAnonymous: (m['isAnonymous'] as int) == 1,
      status: m['status'] as String? ?? 'pending',
    );
  }
}

/// ReportProvider - Manages report state and upload process
/// 
/// Tracks:
/// - Selected image and EXIF data
/// - Description and toggles
/// - Current location and upload progress
/// - Submitted reports list
class ReportProvider extends ChangeNotifier {
  // Image and EXIF data
  String? _imagePath;
  Map<String, dynamic> _exifData = {};

  // Form state
  String _description = '';
  bool _shareAnonymously = false;
  bool _includeDeviceInfo = true;

  // Location state
  Position? _currentPosition;
  bool _isLocationLoading = false;
  String? _locationError;

  // Upload state
  bool _isUploading = false;
  double _uploadProgress = 0.0;

  // Reports list
  List<Report> _reports = [];
  bool _isRefreshing = false;

  // Getters
  String? get imagePath => _imagePath;
  Map<String, dynamic> get exifData => _exifData;
  String get description => _description;
  bool get shareAnonymously => _shareAnonymously;
  bool get includeDeviceInfo => _includeDeviceInfo;
  Position? get currentPosition => _currentPosition;
  bool get isLocationLoading => _isLocationLoading;
  String? get locationError => _locationError;
  bool get isUploading => _isUploading;
  double get uploadProgress => _uploadProgress;
  List<Report> get reports => _reports;
  bool get isRefreshing => _isRefreshing;

  /// Set image and EXIF data
  void setImageAndExif(String path, Map<String, dynamic> exif) {
    _imagePath = path;
    _exifData = exif;
    notifyListeners();
    debugPrint('📸 Image set: $path');
  }

  /// Update description
  void setDescription(String desc) {
    _description = desc;
    notifyListeners();
  }

  /// Toggle anonymous sharing
  void toggleShareAnonymously() {
    _shareAnonymously = !_shareAnonymously;
    notifyListeners();
    debugPrint('🔐 Share anonymously: $_shareAnonymously');
  }

  /// Toggle device info inclusion
  void toggleIncludeDeviceInfo() {
    _includeDeviceInfo = !_includeDeviceInfo;
    notifyListeners();
    debugPrint('📱 Include device info: $_includeDeviceInfo');
  }

  /// Fetch current location
  Future<void> fetchCurrentLocation() async {
    try {
      _isLocationLoading = true;
      _locationError = null;
      notifyListeners();

      // Request location permission
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        final result = await Geolocator.requestPermission();
        if (result == LocationPermission.denied) {
          _locationError = 'Location permission denied';
          _isLocationLoading = false;
          notifyListeners();
          debugPrint('❌ Location permission denied');
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        _locationError = 'Location permission permanently denied';
        _isLocationLoading = false;
        notifyListeners();
        debugPrint('🚫 Location permission permanently denied');
        return;
      }

      // Get current position
      _currentPosition = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );

      _isLocationLoading = false;
      notifyListeners();
      debugPrint(
        '📍 Location fetched: ${_currentPosition?.latitude}, ${_currentPosition?.longitude}',
      );
    } catch (e) {
      _locationError = 'Failed to fetch location: $e';
      _isLocationLoading = false;
      notifyListeners();
      debugPrint('❌ Location error: $e');
    }
  }

  /// Set upload progress
  void setUploadProgress(double progress) {
    _uploadProgress = progress;
    notifyListeners();
  }

  /// Set uploading state
  void setIsUploading(bool value) {
    _isUploading = value;
    notifyListeners();
  }

  /// Reset upload progress
  void resetUploadProgress() {
    _uploadProgress = 0.0;
    notifyListeners();
  }

  /// Add submitted report to list
  void addReport(Report report) {
    _reports.insert(0, report);
    notifyListeners();
    debugPrint('📝 Report added: ${report.id}');
    // Persist to local DB
    try {
      DBService().insertReport(report);
    } catch (e) {
      debugPrint('❌ Failed to persist report: $e');
    }
  }

  /// Fetch/refresh reports from local storage
  Future<void> refreshReports() async {
    try {
      _isRefreshing = true;
      notifyListeners();

      debugPrint('🔄 Refreshing reports...');

      // Simulate API call delay
      // Load from local DB first
      final saved = await DBService().getReports();
      if (saved.isNotEmpty) {
        _reports = saved;
      } else {
        // Fallback mock data for first run
        await Future.delayed(const Duration(milliseconds: 800));
        _reports = [
          Report(
            id: 'REPORT_001',
            description: 'Suspicious vehicle parked on Main Street for over 24 hours',
            imagePath: 'assets/placeholder.png',
            timestamp: DateTime.now().subtract(const Duration(days: 2)),
            latitude: 37.7749,
            longitude: -122.4194,
            authenticityScore: 0.92,
            isAnonymous: false,
            status: 'verified',
          ),
          Report(
            id: 'REPORT_002',
            description: 'Graffiti on the community center building',
            imagePath: 'assets/placeholder.png',
            timestamp: DateTime.now().subtract(const Duration(hours: 6)),
            latitude: 37.7850,
            longitude: -122.4100,
            authenticityScore: 0.85,
            isAnonymous: true,
            status: 'pending',
          ),
        ];
        // Persist mock data
        for (final r in _reports) {
          try {
            DBService().insertReport(r);
          } catch (e) {
            debugPrint('❌ Could not persist mock report: $e');
          }
        }
      }

      _isRefreshing = false;
      notifyListeners();
      debugPrint('✅ Reports refreshed: ${_reports.length} reports');
    } catch (e) {
      debugPrint('❌ Error refreshing reports: $e');
      _isRefreshing = false;
      notifyListeners();
    }
  }

  /// Clear all state
  void clearState() {
    _imagePath = null;
    _exifData = {};
    _description = '';
    _shareAnonymously = false;
    _includeDeviceInfo = true;
    _currentPosition = null;
    _locationError = null;
    _isUploading = false;
    _uploadProgress = 0.0;
    notifyListeners();
  }
}
