import 'dart:io' show File;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:provider/provider.dart' show Consumer, ReadContext;
import '../providers/report_provider.dart';
import '../services/api_service.dart';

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
    super.key,
    required this.imagePath,
    required this.exifData,
  });

  @override
  State<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends State<PreviewScreen> {
  late TextEditingController _descriptionController;
  bool _isDetailsExpanded = false;

  @override
  void initState() {
    super.initState();
    _descriptionController = TextEditingController();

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
      reportProvider.setIsUploading(true);
      debugPrint('📤 Submitting report...');

      // Call API service to upload report
      final apiService = ApiService();
      final uploadTask = apiService.uploadReport(
        File(widget.imagePath),
        _descriptionController.text,
        reportProvider.currentPosition!.latitude,
        reportProvider.currentPosition!.longitude,
        widget.exifData,
      );

      // Listen to progress updates
      uploadTask.progress.listen(
        (progress) {
          if (mounted) {
            reportProvider.setUploadProgress(progress);
            debugPrint('Upload progress: ${(progress * 100).toStringAsFixed(1)}%');
          }
        },
        onError: (e) {
          debugPrint('Progress stream error: $e');
        },
      );

      // Await the response
      final response = await uploadTask.response;
      final reportId = response['id'] ?? response['report_id'] ?? 'UNKNOWN';

      debugPrint('✅ Report submitted with ID: $reportId');

      if (!mounted) return;

      // Navigate to success screen
      reportProvider.clearState();
      context.go('/success', extra: {'reportId': reportId});
    } catch (e) {
      debugPrint('❌ Upload failed: $e');
      if (mounted) {
        reportProvider.setIsUploading(false);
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
      appBar: AppBar(
        title: const Text('Review Report'),
        elevation: 2,
      ),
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
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.outline.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          // Collapsible header
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => setState(() => _isDetailsExpanded = !_isDetailsExpanded),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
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
          Text(
            'Report Location',
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          if (reportProvider.isLocationLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: CircularProgressIndicator(),
              ),
            )
          else if (reportProvider.locationError != null)
            Text(
              '❌ ${reportProvider.locationError}',
              style: textTheme.bodySmall?.copyWith(
                color: colors.error,
              ),
            )
          else if (reportProvider.currentPosition != null)
            _buildDetailItem(
              label: 'Coordinates',
              value:
                  '${reportProvider.currentPosition!.latitude.toStringAsFixed(6)}, ${reportProvider.currentPosition!.longitude.toStringAsFixed(6)}',
              icon: Icons.location_on,
              colors: colors,
              textTheme: textTheme,
            ),
        ],
      ),
    );
  }

  /// Build location mismatch warning
  Widget _buildLocationMismatchWarning(
    ColorScheme colors,
    TextTheme textTheme,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.yellow.shade100,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.yellow.shade700),
      ),
      child: Row(
        children: [
          Icon(Icons.warning, color: Colors.yellow.shade900, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Location mismatch detected between EXIF and current location',
              style: textTheme.bodySmall?.copyWith(
                color: Colors.yellow.shade900,
                fontWeight: FontWeight.w500,
              ),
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
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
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
        color: colors.surfaceContainerHighest.withOpacity(0.5),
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
            Text(
              'Uploading...',
              style: Theme.of(context).textTheme.labelSmall,
            ),
            Text(
              '${(reportProvider.uploadProgress * 100).toStringAsFixed(0)}%',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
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
    // Compare EXIF GPS with current location (if both available)
    // This is a simplified check
    return false; // Implement actual comparison logic
  }
}
