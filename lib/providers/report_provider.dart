import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../services/supabase_service.dart';
import '../services/exif_service.dart';
import '../services/tflite_service.dart';

/// Report model for managing submitted reports
class Report {
  final String id;
  final String? caseNumber;
  final String description;
  final String imagePath;
  final DateTime timestamp;
  final double latitude;
  final double longitude;
  final double? authenticityScore; // Confidence
  final String? aiLabel; // Real, Morphed, AI
  final double? aiConfidence; // Raw AI model confidence
  final bool isAnonymous;
  final String? reporterName;
  final String? reporterContact;
  final String status; // pending, verified, closed
  final String? groupId; // Grouping ID for similar reports

  Report({
    required this.id,
    this.caseNumber,
    required this.description,
    required this.imagePath,
    required this.timestamp,
    required this.latitude,
    required this.longitude,
    this.authenticityScore,
    this.aiLabel,
    this.aiConfidence,
    this.isAnonymous = false,
    this.reporterName,
    this.reporterContact,
    this.status = 'pending',
    this.groupId,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'case_number': caseNumber,
      'description': description,
      'image_path': imagePath,
      'timestamp': timestamp.toIso8601String(),
      'latitude': latitude,
      'longitude': longitude,
      'authenticity_score': authenticityScore,
      'ai_label': aiLabel,
      'ai_confidence': aiConfidence,
      'is_anonymous': isAnonymous,
      'reporter_name': reporterName,
      'reporter_contact': reporterContact,
      'status': status,
      'group_id': groupId,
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
    if (m['is_anonymous'] != null) {
      if (m['is_anonymous'] is bool) {
        anon = m['is_anonymous'] as bool;
      } else {
        anon = (m['is_anonymous'] as int) == 1;
      }
    } else {
      // Fallback for old/missing data
      anon = false;
    }

    return Report(
      id: m['id'] as String,
      caseNumber: m['case_number'] as String?,
      description: m['description'] as String? ?? '',
      imagePath: m['image_path'] as String? ?? '',
      timestamp: ts,
      latitude: (m['latitude'] as num).toDouble(),
      longitude: (m['longitude'] as num).toDouble(),
      authenticityScore: m['authenticity_score'] != null
          ? (m['authenticity_score'] as num).toDouble()
          : null,
      aiLabel: m['ai_label'] as String?,
      aiConfidence: m['ai_confidence'] != null
          ? (m['ai_confidence'] as num).toDouble()
          : null,
      isAnonymous: anon,
      reporterName: m['reporter_name'] as String?,
      reporterContact: m['reporter_contact'] as String?,
      status: m['status'] as String? ?? 'pending',
      groupId: m['group_id'] as String?,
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

  // Model Classification Results
  String? _aiLabel;
  double? _aiConfidence;
  bool _isAnalyzing = false;

  // Form state
  String _description = '';
  bool _shareAnonymously = true;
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

  // AI Getters
  String? get aiLabel => _aiLabel;
  double? get aiConfidence => _aiConfidence;
  bool get isAnalyzing => _isAnalyzing;

  /// Set image and EXIF data, and trigger classification
  Future<void> setImageAndExif(String path, Map<String, dynamic> exif) async {
    _imagePath = path;
    _exifData = exif;

    // Reset AI state
    _aiLabel = null;
    _aiConfidence = null;
    _isAnalyzing = true;

    notifyListeners();
    debugPrint('📸 Image set: $path');

    // Trigger analysis in background
    _analyzeImage(path);
  }

  Future<void> _analyzeImage(String path) async {
    try {
      final result = await TfliteService().classifyImage(path);
      _aiLabel = result['label'];
      _aiConfidence = result['confidence'];
      debugPrint('🧠 Analysis complete: $_aiLabel ($_aiConfidence)');
    } catch (e) {
      debugPrint('❌ Analysis failed: $e');
    } finally {
      _isAnalyzing = false;
      notifyListeners();
    }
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

  /// Calculate Trust Score based on reduction rules
  /// Base: 100%
  /// - AI/Morphed detected: -50%
  /// - No GPS: -10%
  /// - No Metadata: -10%
  double calculateTrustScore() {
    double score = 1.0;

    // 1. AI Detection
    if (_aiLabel != null && _aiLabel != 'Real') {
      score -= 0.50;
    }

    // 2. Metadata Existence
    // Check if map is substantively empty (keys other than internal usage)
    if (_exifData.isEmpty) {
      score -= 0.10;
    }

    // 3. GPS Existence
    // Note: If map is empty, this will also be true, stacking to -0.10 + -0.10 = -0.20
    if (_exifData['latitude'] == null || _exifData['longitude'] == null) {
      score -= 0.10;
    }

    return score.clamp(0.0, 1.0);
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

  /// Submit report
  Future<Report> submitReport(Report report) async {
    try {
      _isUploading = true;
      _uploadProgress = 0.0;
      notifyListeners();

      // Ensure analysis is done if it was pending
      if (_isAnalyzing) {
        await Future.delayed(const Duration(seconds: 1));
      }

      // 1. Generate Case Number
      // Fetch next available case number from Supabase
      final caseNumber = await SupabaseService().getNextCaseNumber();
      debugPrint('🔢 Generated Case ID: $caseNumber');

      setUploadProgress(0.1);

      // 2. Upload Image to Supabase Storage
      String publicUrl = report.imagePath; // Default fallback
      if (report.imagePath.isNotEmpty && !report.imagePath.startsWith('http')) {
        // It is a local file
        final extension = report.imagePath.split('.').last;
        final fileName = '$caseNumber.$extension';

        // Using the case number as the file name
        publicUrl = await SupabaseService().uploadImage(
          report.imagePath,
          fileName,
        );
        setUploadProgress(0.5);
      }

      // 3. Find Matching Group (Optional Step)
      String? matchedGroupId = await SupabaseService().findMatchingGroupId(
        report.latitude,
        report.longitude,
        report.description,
      );

      // If we found a match, ensure the matched report (and its group) is updated
      if (matchedGroupId != null) {
        // This ensures the original report also gets this group_id if it didn't have one
        await SupabaseService().updateReportGroupId(
          matchedGroupId,
          matchedGroupId,
        );
      }

      // 4. Create Final Report Object
      final finalReport = Report(
        id: report.id,
        caseNumber: caseNumber,
        description: report.description,
        imagePath: publicUrl, // Updated with Supabase URL
        timestamp: report.timestamp,
        latitude: report.latitude,
        longitude: report.longitude,
        authenticityScore: report.authenticityScore,
        aiLabel: report.aiLabel,
        aiConfidence: report.aiConfidence,
        isAnonymous: report.isAnonymous,
        reporterName: report.reporterName,
        reporterContact: report.reporterContact,
        status: report.status,
        groupId: matchedGroupId,
      );

      setUploadProgress(0.8);

      // 4. Persist to Supabase DB
      await SupabaseService().insertReport(finalReport);

      setUploadProgress(1.0);

      // Update local list
      _reports.insert(0, finalReport);
      debugPrint('📝 Report submitted: ${finalReport.id} (Case: $caseNumber)');

      _isUploading = false;
      notifyListeners();

      return finalReport;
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

  /// Update report status in Supabase and local list
  Future<void> updateReportStatus(String id, String status) async {
    try {
      await SupabaseService().updateReportStatus(id, status);

      // Update local list
      final index = _reports.indexWhere((r) => r.id == id);
      if (index != -1) {
        final r = _reports[index];
        _reports[index] = Report(
          id: r.id,
          caseNumber: r.caseNumber,
          description: r.description,
          imagePath: r.imagePath,
          timestamp: r.timestamp,
          latitude: r.latitude,
          longitude: r.longitude,
          authenticityScore: r.authenticityScore,
          aiLabel: r.aiLabel,
          aiConfidence: r.aiConfidence,
          isAnonymous: r.isAnonymous,
          reporterName: r.reporterName,
          reporterContact: r.reporterContact,
          status: status,
          groupId: r.groupId,
        );
        notifyListeners();
      }
    } catch (e) {
      debugPrint('❌ Error updating report status: $e');
      rethrow;
    }
  }

  /// Clear all state
  void clearState() {
    _imagePath = null;
    _exifData = {};
    _description = '';
    _shareAnonymously = true;
    _includeDeviceInfo = true;
    _currentPosition = null;
    _locationError = null;
    _isUploading = false;
    _uploadProgress = 0.0;
    _aiLabel = null;
    _aiConfidence = null;
    _isAnalyzing = false;
    notifyListeners();
  }
}
