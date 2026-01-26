import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../services/supabase_service.dart';
import '../services/exif_service.dart';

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
      'timestamp': timestamp
          .toIso8601String(), // Standarize on ISO for JSON/Supabase
      'latitude': latitude,
      'longitude': longitude,
      'authenticityScore': authenticityScore,
      'isAnonymous': isAnonymous,
      'status': status,
    };
  }

  factory Report.fromMap(Map<String, dynamic> m) {
    DateTime ts;
    if (m['timestamp'] is int) {
      ts = DateTime.fromMillisecondsSinceEpoch(m['timestamp'] as int);
    } else if (m['timestamp'] is String) {
      ts = DateTime.parse(m['timestamp'] as String);
    } else {
      ts = DateTime.now();
    }

    bool anon;
    if (m['isAnonymous'] is bool) {
      anon = m['isAnonymous'] as bool;
    } else {
      anon = (m['isAnonymous'] as int) == 1;
    }

    return Report(
      id: m['id'] as String,
      description: m['description'] as String? ?? '',
      imagePath: m['imagePath'] as String? ?? '',
      timestamp: ts,
      latitude: (m['latitude'] as num).toDouble(),
      longitude: (m['longitude'] as num).toDouble(),
      authenticityScore: m['authenticityScore'] != null
          ? (m['authenticityScore'] as num).toDouble()
          : null,
      isAnonymous: anon,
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

  // Verification state
  double? _distanceMismatch; // In meters, null if not calculated
  bool get hasLocationMismatch =>
      _distanceMismatch != null && _distanceMismatch! > 200; // 200m threshold
  double? get distanceMismatch => _distanceMismatch;

  /// Fetch current location
  Future<void> fetchCurrentLocation() async {
    try {
      _isLocationLoading = true;
      _locationError = null;
      _distanceMismatch = null; // Reset mismatch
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

      // Verify location consistency if EXIF data is available
      if (_exifData.containsKey('latitude') &&
          _exifData.containsKey('longitude')) {
        final imgLat = _exifData['latitude'] as double?;
        final imgLng = _exifData['longitude'] as double?;

        if (imgLat != null && imgLng != null && _currentPosition != null) {
          _distanceMismatch = ExifService.calculateDistance(
            imgLat,
            imgLng,
            _currentPosition!.latitude,
            _currentPosition!.longitude,
          );

          if (hasLocationMismatch) {
            debugPrint(
              '⚠️ Location mismatch: ${_distanceMismatch!.toStringAsFixed(1)}m',
            );
          } else {
            debugPrint(
              '✅ Location verified: Match within range (${_distanceMismatch!.toStringAsFixed(1)}m)',
            );
          }
        }
      }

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

  /// Submit report (simulates upload + persist)
  Future<void> submitReport(Report report) async {
    try {
      _isUploading = true;
      _uploadProgress = 0.0;
      notifyListeners();

      // Simulate upload progress
      for (int i = 1; i <= 10; i++) {
        await Future.delayed(const Duration(milliseconds: 100));
        _uploadProgress = i / 10;
        notifyListeners();
      }

      // Persist to Supabase
      await SupabaseService().insertReport(report);

      // Update local list
      _reports.insert(0, report);
      debugPrint('📝 Report submitted: ${report.id}');

      _isUploading = false;
      notifyListeners();
    } catch (e) {
      _isUploading = false;
      notifyListeners();
      debugPrint('❌ Failed to submit report: $e');
      rethrow;
    }
  }

  /// Add submitted report to list (local only)
  void addReport(Report report) {
    _reports.insert(0, report);
    notifyListeners();
  }

  /// Fetch/refresh reports from local storage
  Future<void> refreshReports() async {
    try {
      _isRefreshing = true;
      notifyListeners();

      debugPrint('🔄 Refreshing reports...');

      // Simulate API call delay
      // Load from local DB first
      // Load from Supabase
      final saved = await SupabaseService().getReports();
      _reports = saved;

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
