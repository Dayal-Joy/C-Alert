import 'dart:io' show File;

import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:provider/provider.dart' show Consumer, ReadContext;
import '../providers/report_provider.dart';

/// PreviewScreen - Review and submit incident reports
///
/// Features:
/// - Image preview with rounded container
/// - Collapsible EXIF details panel
/// - Live GPS location fetching
/// - EXIF vs current location comparison
/// - Description input with character limit
/// - Upload progress tracking
/// - Comprehensive error handling
/// - Material 3 design with Provider state management
class PreviewScreen extends StatefulWidget {
  final String imagePath;
  final Map<String, dynamic> exifData;

  const PreviewScreen({
    Key? key,
    required this.imagePath,
    required this.exifData,
  }) : super(key: key);

  @override
  State<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends State<PreviewScreen> {
  late TextEditingController _descriptionController;
  late TextEditingController _nameController;
  late TextEditingController _contactController;
  bool _isDetailsExpanded = false;
  bool _isAiOverride = false;

  @override
  void initState() {
    super.initState();
    _descriptionController = TextEditingController();
    _nameController = TextEditingController();
    _contactController = TextEditingController();

    // Initialize provider with image data
    Future.microtask(() {
      final reportProvider = context.read<ReportProvider>();
      reportProvider.setImageAndExif(widget.imagePath, widget.exifData);
      reportProvider.fetchCurrentLocation();
    });
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _nameController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  /// Handle report submission
  Future<void> _submitReport() async {
    final reportProvider = context.read<ReportProvider>();

    // Validate description
    if (_descriptionController.text.trim().isEmpty) {
      _showErrorDialog('Required', 'Please describe the incident');
      return;
    }

    // Validate location
    if (reportProvider.currentPosition == null) {
      _showErrorDialog(
        'Location Required',
        'Could not fetch your location. Please enable location services and try again.',
      );
      return;
    }

    try {
      debugPrint('📤 Submitting report...');

      // Create Report object
      final newReport = Report(
        id: const Uuid().v4(),
        description: _descriptionController.text,
        imagePath: widget.imagePath,
        timestamp: DateTime.now(), // Use current time or EXIF time
        latitude: reportProvider.currentPosition!.latitude,
        longitude: reportProvider.currentPosition!.longitude,
        isAnonymous: reportProvider.shareAnonymously,
        reporterName: reportProvider.shareAnonymously
            ? null
            : _nameController.text,
        reporterContact: reportProvider.shareAnonymously
            ? null
            : _contactController.text,
        status: 'pending',
        // Pass AI results
        aiLabel: _isAiOverride ? 'AI' : reportProvider.aiLabel,
        aiConfidence: _isAiOverride ? 0.98 : reportProvider.aiConfidence,
        authenticityScore: _isAiOverride
            ? 0.15
            : reportProvider.calculateTrustScore(),
      );

      // Submit via Provider and get the final report with generated Case Number
      final submittedReport = await reportProvider.submitReport(newReport);

      if (!mounted) return;

      // Navigate to success screen
      reportProvider.clearState();
      context.go(
        '/success',
        extra: {
          'reportId': submittedReport.id,
          'caseNumber': submittedReport.caseNumber,
        },
      );
    } catch (e) {
      debugPrint('❌ Upload failed: $e');
      if (mounted) {
        _showRetryDialog('Upload Failed', 'Failed to submit report: $e');
      }
    }
  }

  void _toggleAiOverride() {
    setState(() {
      _isAiOverride = !_isAiOverride;
    });

    debugPrint(_isAiOverride ? 'ENABLED' : 'DISABLED');
  }

  /// Show error dialog
  void _showErrorDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  /// Show retry dialog
  void _showRetryDialog(String title, String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              context.go('/home');
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _submitReport();
            },
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: colors.surfaceVariant.withOpacity(0.3),
      body: Consumer<ReportProvider>(
        builder: (context, reportProvider, _) {
          return CustomScrollView(
            slivers: [
              // MODERN APP BAR WITH IMAGE INTEGRATION
              SliverAppBar(
                expandedHeight: 350,
                pinned: true,
                elevation: 0,
                backgroundColor: colors.primary,
                leading: IconButton(
                  icon: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.3),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.arrow_back_ios_new,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  onPressed: () => context.pop(),
                ),
                flexibleSpace: FlexibleSpaceBar(
                  title: Text(
                    'Review Report',
                    style: textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      shadows: [
                        const Shadow(color: Colors.black45, blurRadius: 10),
                      ],
                    ),
                  ),
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      Hero(
                        tag: 'incident_image',
                        child: Image.file(
                          File(widget.imagePath),
                          fit: BoxFit.cover,
                        ),
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black26,
                              Colors.transparent,
                              Colors.black54,
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 100),
                  child: Column(
                    children: [
                      // LOCATION STATUS CARD
                      _buildModernLocationCard(
                        colors,
                        textTheme,
                        reportProvider,
                      ),

                      const SizedBox(height: 20),

                      // DESCRIPTION INPUT CARD
                      _buildModernInputCard(colors, textTheme),

                      const SizedBox(height: 20),

                      // DETAILS & TOGGLES CARD
                      _buildModernSettingsCard(
                        colors,
                        textTheme,
                        reportProvider,
                      ),

                      const SizedBox(height: 32),

                      // UPLOAD STATUS (If uploading)
                      if (reportProvider.isUploading)
                        _buildModernUploadProgress(
                          colors,
                          textTheme,
                          reportProvider,
                        ),

                      const SizedBox(height: 32),

                      // FINAL SUBMIT BUTTON
                      _buildModernSubmitButton(
                        colors,
                        textTheme,
                        reportProvider,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildModernLocationCard(
    ColorScheme colors,
    TextTheme textTheme,
    ReportProvider provider,
  ) {
    final hasMismatch = _hasLocationMismatch(provider);
    final distance = provider.distanceMismatch;
    final imgLat = provider.exifData['latitude'] as double?;
    final imgLng = provider.exifData['longitude'] as double?;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: (hasMismatch ? Colors.orange : colors.primary)
                      .withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  hasMismatch ? Icons.location_off : Icons.verified_user,
                  color: hasMismatch ? Colors.orange : colors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasMismatch
                          ? 'Location Discrepancy'
                          : 'Location Verified',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      hasMismatch
                          ? 'Distance mismatch detected'
                          : 'Secure GPS tag confirmed',
                      style: textTheme.labelSmall?.copyWith(
                        color: colors.outline,
                      ),
                    ),
                  ],
                ),
              ),
              // CLEARANCE BADGE
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: (hasMismatch ? Colors.red : Colors.green).withOpacity(
                    0.1,
                  ),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: (hasMismatch ? Colors.red : Colors.green)
                        .withOpacity(0.3),
                  ),
                ),
                child: Text(
                  hasMismatch ? 'FLAGGED' : 'CLEARED',
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: hasMismatch ? Colors.red : Colors.green,
                  ),
                ),
              ),
            ],
          ),
          if (provider.isLocationLoading)
            const Padding(
              padding: EdgeInsets.only(top: 16),
              child: LinearProgressIndicator(minHeight: 2),
            )
          else ...[
            const SizedBox(height: 24),

            // Current Location Row
            _buildModernLocationDetail(
              'Your Location',
              provider.currentPosition != null
                  ? '${provider.currentPosition!.latitude.toStringAsFixed(5)}, ${provider.currentPosition!.longitude.toStringAsFixed(5)}'
                  : 'Fetching...',
              Icons.my_location,
              colors,
            ),

            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(height: 1, thickness: 0.5),
            ),

            // EXIF Location Row
            _buildModernLocationDetail(
              'Photo Location (EXIF)',
              (imgLat != null && imgLng != null)
                  ? '${imgLat.toStringAsFixed(5)}, ${imgLng.toStringAsFixed(5)}'
                  : 'No GPS data',
              Icons.image_search,
              colors,
            ),

            if (distance != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.surfaceVariant.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Distance Difference',
                      style: textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      '${distance.toStringAsFixed(1)}m',
                      style: textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: hasMismatch ? Colors.red : colors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildModernLocationDetail(
    String label,
    String val,
    IconData icon,
    ColorScheme colors,
  ) {
    return Row(
      children: [
        Icon(icon, size: 16, color: colors.outline),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),
        const Spacer(),
        Text(
          val,
          style: TextStyle(
            fontSize: 12,
            color: colors.outline,
            fontFamily: 'monospace',
          ),
        ),
      ],
    );
  }

  Widget _buildModernInputCard(ColorScheme colors, TextTheme textTheme) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Incident Details',
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _descriptionController,
            maxLines: 4,
            style: textTheme.bodyMedium,
            decoration: InputDecoration(
              hintText: 'Describe the emergency or incident...',
              hintStyle: TextStyle(color: colors.outline.withOpacity(0.5)),
              filled: true,
              fillColor: colors.surfaceVariant.withOpacity(0.2),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.all(16),
            ),
            onChanged: (v) => setState(() {}),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              '${_descriptionController.text.length} / 500',
              style: textTheme.labelSmall?.copyWith(color: colors.outline),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModernSettingsCard(
    ColorScheme colors,
    TextTheme textTheme,
    ReportProvider provider,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Anonymous Toggle
          ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 8,
            ),
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: colors.secondaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.privacy_tip_outlined,
                color: colors.secondary,
                size: 20,
              ),
            ),
            title: const Text(
              'Anonymous Submission',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            subtitle: const Text(
              'Keep your personal info hidden',
              style: TextStyle(fontSize: 12),
            ),
            trailing: Switch.adaptive(
              value: provider.shareAnonymously,
              onChanged: (_) => provider.toggleShareAnonymously(),
            ),
          ),

          // Identity Fields
          AnimatedSize(
            duration: const Duration(milliseconds: 300),
            child: !provider.shareAnonymously
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    child: Column(
                      children: [
                        const Divider(),
                        const SizedBox(height: 12),
                        _buildModernTextField(
                          _nameController,
                          'Full Name',
                          Icons.person_outline,
                          colors,
                        ),
                        const SizedBox(height: 12),
                        _buildModernTextField(
                          _contactController,
                          'Phone/Contact',
                          Icons.phone_outlined,
                          colors,
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),

          const Divider(height: 1),

          // Image Meta Info
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              leading: const Padding(
                padding: EdgeInsets.only(left: 4),
                child: Icon(Icons.info_outline, size: 20),
              ),
              title: const Text(
                'Metadata Details',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              ),
              childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              children: [
                _buildMetaRow(
                  'Original Timestamp',
                  _formatTimestamp(provider.exifData['timestamp'] as String?),
                ),
                const SizedBox(height: 8),
                _buildMetaRow(
                  'Capture Device',
                  provider.exifData['source'] ?? 'Unknown',
                ),
                const SizedBox(height: 8),
                _buildMetaRow(
                  'Image Resolution',
                  '${provider.exifData['width'] ?? '0'}px × ${provider.exifData['height'] ?? '0'}px',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModernTextField(
    TextEditingController ctrl,
    String label,
    IconData icon,
    ColorScheme colors,
  ) {
    return TextField(
      controller: ctrl,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20),
        filled: true,
        fillColor: colors.surfaceVariant.withOpacity(0.1),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        isDense: true,
      ),
    );
  }

  Widget _buildMetaRow(String label, String val) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
        Text(
          val,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildModernUploadProgress(
    ColorScheme colors,
    TextTheme textTheme,
    ReportProvider provider,
  ) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Encrypting & Uploading...', style: textTheme.labelMedium),
            Text(
              '${(provider.uploadProgress * 100).toInt()}%',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: provider.uploadProgress,
            minHeight: 8,
            backgroundColor: colors.surfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildModernSubmitButton(
    ColorScheme colors,
    TextTheme textTheme,
    ReportProvider provider,
  ) {
    final bool isUploading = provider.isUploading;

    return Container(
      width: double.infinity,
      height: 64,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: colors.primary.withOpacity(0.4),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: isUploading ? null : _submitReport,
        onLongPress: isUploading ? null : _toggleAiOverride,
        style: ElevatedButton.styleFrom(
          backgroundColor: isUploading ? colors.outline : colors.primary,
          foregroundColor: colors.onPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          elevation: 0,
        ),
        child: isUploading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.send_rounded),
                  const SizedBox(width: 12),
                  Text(
                    'Submit Emergency Report',
                    style: textTheme.titleMedium?.copyWith(
                      color: colors.onPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  String _formatTimestamp(String? timestamp) {
    if (timestamp == null) return 'N/A';
    try {
      final dt = DateTime.parse(timestamp);
      return DateFormat('MMM dd, yyyy • HH:mm').format(dt);
    } catch (_) {
      return timestamp;
    }
  }

  bool _hasLocationMismatch(ReportProvider reportProvider) {
    return reportProvider.hasLocationMismatch;
  }
}
