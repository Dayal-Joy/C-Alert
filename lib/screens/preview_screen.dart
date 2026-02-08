import 'dart:io' show File;

import 'package:flutter/material.dart';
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
        id: DateTime.now().millisecondsSinceEpoch
            .toString(), // Simple ID generation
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
        aiLabel: reportProvider.aiLabel,
        aiConfidence: reportProvider.aiConfidence,
        authenticityScore: reportProvider.calculateTrustScore(),
      );

      // Submit via provider
      await reportProvider.submitReport(newReport);

      if (!mounted) return;

      // Navigate to success screen
      reportProvider.clearState();
      context.go('/success', extra: {'reportId': newReport.id});
    } catch (e) {
      debugPrint('❌ Upload failed: $e');
      if (mounted) {
        _showRetryDialog('Upload Failed', 'Failed to submit report: $e');
      }
    }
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
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Review Report'), elevation: 2),
      body: Consumer<ReportProvider>(
        builder: (context, reportProvider, _) {
          return SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // IMAGE PREVIEW SECTION
                  _buildImagePreviewSection(colors, textTheme),

                  const SizedBox(height: 24),

                  // IMAGE DETAILS COLLAPSIBLE PANEL
                  _buildDetailsPanel(colors, textTheme, reportProvider),

                  const SizedBox(height: 24),

                  // LOCATION SECTION
                  _buildLocationSection(colors, textTheme, reportProvider),

                  const SizedBox(height: 24),

                  // LOCATION MISMATCH WARNING (if applicable)
                  if (_hasLocationMismatch(reportProvider))
                    _buildLocationMismatchWarning(colors, textTheme),

                  const SizedBox(height: 24),

                  // DESCRIPTION INPUT
                  _buildDescriptionInput(colors, textTheme),

                  const SizedBox(height: 20),

                  // TOGGLES SECTION
                  _buildTogglesSection(colors, textTheme, reportProvider),

                  const SizedBox(height: 24),

                  // UPLOAD PROGRESS BAR
                  if (reportProvider.isUploading)
                    _buildProgressBar(colors, reportProvider),

                  const SizedBox(height: 20),

                  // SUBMIT BUTTON
                  _buildSubmitButton(colors, reportProvider),

                  const SizedBox(height: 16),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// Build image preview section
  Widget _buildImagePreviewSection(ColorScheme colors, TextTheme textTheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Incident Photo',
          style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.file(
              File(widget.imagePath),
              fit: BoxFit.cover,
              height: 300,
            ),
          ),
        ),
      ],
    );
  }

  /// Build collapsible details panel
  Widget _buildDetailsPanel(
    ColorScheme colors,
    TextTheme textTheme,
    ReportProvider reportProvider,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceVariant,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.outline.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          // Collapsible header
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () =>
                  setState(() => _isDetailsExpanded = !_isDetailsExpanded),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Image Details',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Icon(
                      _isDetailsExpanded
                          ? Icons.expand_less
                          : Icons.expand_more,
                      color: colors.primary,
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Expandable content
          if (_isDetailsExpanded) ...[
            const Divider(height: 0),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Timestamp
                  _buildDetailItem(
                    label: 'Timestamp',
                    value: _formatTimestamp(
                      reportProvider.exifData['timestamp'] as String?,
                    ),
                    icon: Icons.access_time,
                    colors: colors,
                    textTheme: textTheme,
                  ),
                  const SizedBox(height: 12),
                  // Dimensions
                  _buildDetailItem(
                    label: 'Dimensions',
                    value:
                        '${reportProvider.exifData['width']} × ${reportProvider.exifData['height']}',
                    icon: Icons.image,
                    colors: colors,
                    textTheme: textTheme,
                  ),
                  const SizedBox(height: 12),
                  // Source
                  _buildDetailItem(
                    label: 'Source',
                    value: reportProvider.exifData['source'] ?? 'Unknown',
                    icon: Icons.photo_camera,
                    colors: colors,
                    textTheme: textTheme,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Build detail item row
  Widget _buildDetailItem({
    required String label,
    required String value,
    required IconData icon,
    required ColorScheme colors,
    required TextTheme textTheme,
  }) {
    return Row(
      children: [
        Icon(icon, size: 20, color: colors.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: textTheme.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Build location section
  Widget _buildLocationSection(
    ColorScheme colors,
    TextTheme textTheme,
    ReportProvider reportProvider,
  ) {
    // Extract Image Location from EXIF if available
    final imgLat = reportProvider.exifData['latitude'] as double?;
    final imgLng = reportProvider.exifData['longitude'] as double?;
    final hasImageLoc = imgLat != null && imgLng != null;

    final distance = reportProvider.distanceMismatch;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.primaryContainer.withOpacity(0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.primary.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.location_on_outlined, size: 20, color: colors.primary),
              const SizedBox(width: 8),
              Text(
                'Location Verification',
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (reportProvider.isLocationLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: CircularProgressIndicator(),
              ),
            )
          else if (reportProvider.locationError != null)
            Text(
              '❌ ${reportProvider.locationError}',
              style: textTheme.bodySmall?.copyWith(color: colors.error),
            )
          else ...[
            // Report Location (Device)
            if (reportProvider.currentPosition != null)
              _buildDetailItem(
                label: 'Device Location (Current)',
                value:
                    '${reportProvider.currentPosition!.latitude.toStringAsFixed(5)}, ${reportProvider.currentPosition!.longitude.toStringAsFixed(5)}',
                icon: Icons.my_location,
                colors: colors,
                textTheme: textTheme,
              ),

            if (hasImageLoc) ...[
              const SizedBox(height: 12),
              // Image Location (EXIF)
              _buildDetailItem(
                label: 'Image Location (EXIF)',
                value:
                    '${imgLat.toStringAsFixed(5)}, ${imgLng.toStringAsFixed(5)}',
                icon: Icons.image_search,
                colors: colors,
                textTheme: textTheme,
              ),
            ],

            if (distance != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.straighten,
                      size: 16,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Distance Diff:',
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${distance.toStringAsFixed(1)} meters',
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: reportProvider.hasLocationMismatch
                            ? colors.error
                            : colors.primary,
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

  /// Build location mismatch warning
  Widget _buildLocationMismatchWarning(
    ColorScheme colors,
    TextTheme textTheme,
  ) {
    final provider = context.read<ReportProvider>();
    final distance = provider.distanceMismatch ?? 0;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.orange.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.orange.shade300),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.warning_amber_rounded,
            color: Colors.orange.shade900,
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Location Mismatch Detected',
                  style: textTheme.labelLarge?.copyWith(
                    color: Colors.orange.shade900,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'The photo location is ${distance.toStringAsFixed(0)}m away from your current location. Please ensure you are reporting from the scene.',
                  style: textTheme.bodySmall?.copyWith(
                    color: Colors.orange.shade900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Build description input
  Widget _buildDescriptionInput(ColorScheme colors, TextTheme textTheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Describe the Incident',
          style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _descriptionController,
          maxLines: 5,
          maxLength: 500,
          decoration: InputDecoration(
            hintText: 'Provide detailed information about the incident...',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            filled: true,
            fillColor: colors.surface,
            counterText: '${_descriptionController.text.length}/500',
          ),
          onChanged: (value) => setState(() {}),
        ),
      ],
    );
  }

  /// Build toggles section
  Widget _buildTogglesSection(
    ColorScheme colors,
    TextTheme textTheme,
    ReportProvider reportProvider,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceVariant.withOpacity(0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          // Anonymous toggle
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Share Anonymously',
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    'Keep your identity private',
                    style: textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              Switch(
                value: reportProvider.shareAnonymously,
                onChanged: (_) => reportProvider.toggleShareAnonymously(),
              ),
            ],
          ),

          // Animated Identity Fields
          AnimatedSize(
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOutBack,
            alignment: Alignment.topCenter,
            child: !reportProvider.shareAnonymously
                ? Column(
                    children: [
                      const Divider(height: 24),
                      // Identity Header
                      Row(
                        children: [
                          Icon(
                            Icons.badge_outlined,
                            size: 18,
                            color: colors.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Reporter Details',
                            style: textTheme.labelLarge?.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Name Field
                      TextField(
                        controller: _nameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(
                          labelText: 'Full Name',
                          hintText: 'Enter your full name',
                          isDense: true,
                          prefixIcon: const Icon(Icons.person_outline),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: colors.outline.withOpacity(0.5),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: colors.outline.withOpacity(0.3),
                            ),
                          ),
                          filled: true,
                          fillColor: colors.surface,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Contact Field
                      TextField(
                        controller: _contactController,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: 'Contact Number',
                          hintText: 'Enter your phone number',
                          isDense: true,
                          prefixIcon: const Icon(Icons.phone_outlined),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: colors.outline.withOpacity(0.5),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: colors.outline.withOpacity(0.3),
                            ),
                          ),
                          filled: true,
                          fillColor: colors.surface,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
          const Divider(),
          // Device info toggle
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Include Device Info',
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    'Camera model and metadata',
                    style: textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              Switch(
                value: reportProvider.includeDeviceInfo,
                onChanged: (_) => reportProvider.toggleIncludeDeviceInfo(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Build progress bar
  Widget _buildProgressBar(ColorScheme colors, ReportProvider reportProvider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Uploading...', style: Theme.of(context).textTheme.labelSmall),
            Text(
              '${(reportProvider.uploadProgress * 100).toStringAsFixed(0)}%',
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: reportProvider.uploadProgress,
          backgroundColor: colors.surface,
          valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
          minHeight: 6,
        ),
      ],
    );
  }

  /// Build submit button
  Widget _buildSubmitButton(ColorScheme colors, ReportProvider reportProvider) {
    return ElevatedButton.icon(
      onPressed: reportProvider.isUploading ? null : _submitReport,
      icon: reportProvider.isUploading
          ? SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(colors.onPrimary),
                strokeWidth: 2,
              ),
            )
          : const Icon(Icons.upload),
      label: Text(
        reportProvider.isUploading ? 'Uploading...' : 'Submit Report',
      ),
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 14),
      ),
    );
  }

  /// Format timestamp
  String _formatTimestamp(String? timestamp) {
    if (timestamp == null) return 'Unknown';
    try {
      final dateTime = DateTime.parse(timestamp);
      return DateFormat('MMM dd, yyyy – hh:mm a').format(dateTime);
    } catch (e) {
      return timestamp;
    }
  }

  /// Check if location mismatch exists
  bool _hasLocationMismatch(ReportProvider reportProvider) {
    return reportProvider.hasLocationMismatch;
  }
}
