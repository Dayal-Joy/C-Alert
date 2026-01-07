import 'package:flutter/material.dart';
import 'package:flutter_exif_rotation/flutter_exif_rotation.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

/// ReportChoiceScreen - Choose how to submit incident evidence
/// 
/// Features:
/// - Camera permission handling with dialog retry
/// - Gallery image picker with EXIF rotation normalization
/// - Fade-in animation for buttons
/// - Comprehensive error handling
/// - Safety disclaimer text
class ReportChoiceScreen extends StatefulWidget {
  const ReportChoiceScreen({Key? key}) : super(key: key);

  @override
  State<ReportChoiceScreen> createState() => _ReportChoiceScreenState();
}

class _ReportChoiceScreenState extends State<ReportChoiceScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  final ImagePicker _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _setupFadeInAnimation();
  }

  /// Setup fade-in animation for buttons
  void _setupFadeInAnimation() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  /// Handle capture photo button tap
  /// Checks camera permission and navigates to camera screen
  Future<void> _handleCapturePhoto() async {
    debugPrint('📸 Capture Photo button tapped...');

    try {
      final cameraStatus = await Permission.camera.request();

      if (cameraStatus.isGranted) {
        debugPrint('✅ Camera permission granted');
        // Navigate to camera screen
        if (mounted) {
          context.go('/camera');
        }
      } else if (cameraStatus.isDenied) {
        debugPrint('❌ Camera permission denied');
        if (mounted) {
          _showPermissionDeniedDialog('Camera');
        }
      } else if (cameraStatus.isPermanentlyDenied) {
        debugPrint('🚫 Camera permission permanently denied');
        if (mounted) {
          _showPermissionPermanentlyDeniedDialog('Camera');
        }
      }
    } catch (e) {
      debugPrint('❌ Error requesting camera permission: $e');
      if (mounted) {
        _showErrorDialog('Permission Error', 'Failed to request camera access');
      }
    }
  }

  /// Handle upload from gallery button tap
  /// Opens image picker and processes selected image
  Future<void> _handleUploadFromGallery() async {
    debugPrint('🖼️ Upload From Gallery button tapped...');

    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );

      if (pickedFile == null) {
        debugPrint('⚠️ No image selected from gallery');
        return;
      }

      debugPrint('📁 Image selected: ${pickedFile.path}');

      // Show loading dialog while processing
      if (mounted) {
        _showLoadingDialog();
      }

      // Normalize EXIF orientation
      final rotatedImagePath = await FlutterExifRotation.rotateImage(
        path: pickedFile.path,
      );

      debugPrint('✅ Image EXIF rotation normalized: $rotatedImagePath');

      if (!mounted) return;
      Navigator.of(context).pop(); // Close loading dialog

      // Navigate to preview screen with image path
      context.go(
        '/preview',
        extra: {
          'imagePath': rotatedImagePath,
          'originalPath': pickedFile.path,
        },
      );
    } catch (e) {
      debugPrint('❌ Error picking image from gallery: $e');
      if (mounted) {
        Navigator.of(context).pop(); // Close loading dialog
        _showErrorDialog(
          'Gallery Error',
          'Failed to load image from gallery: $e',
        );
      }
    }
  }

  /// Show dialog when camera permission is denied
  void _showPermissionDeniedDialog(String permission) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Permission Required'),
        content: Text(
          '$permission permission is required to capture incident photos. '
          'Please grant this permission to continue.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _handleCapturePhoto(); // Retry
            },
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  /// Show dialog when permission is permanently denied
  void _showPermissionPermanentlyDeniedDialog(String permission) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Permission Permanently Denied'),
        content: Text(
          '$permission permission has been permanently denied. '
          'Please enable it in app settings to use this feature.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              openAppSettings();
              debugPrint('📲 Opening app settings...');
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  /// Show loading dialog during image processing
  void _showLoadingDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) => const AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Processing image...'),
          ],
        ),
      ),
    );
  }

  /// Show error dialog
  void _showErrorDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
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
        title: const Text('Submit Evidence'),
        elevation: 2,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title
                Text(
                  'Submit Evidence',
                  style: textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colors.onBackground,
                  ),
                ),

                const SizedBox(height: 8),

                // Subtitle
                Text(
                  'Choose how you want to upload the incident image.',
                  style: textTheme.bodyLarge?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),

                const SizedBox(height: 48),

                // Fade-in animated buttons
                FadeTransition(
                  opacity: _fadeAnimation,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Capture Photo Button
                      _buildChoiceButton(
                        context: context,
                        icon: Icons.camera_alt_outlined,
                        label: 'Capture Photo',
                        description: 'Take a photo using your camera',
                        onPressed: _handleCapturePhoto,
                        colors: colors,
                        textTheme: textTheme,
                      ),

                      const SizedBox(height: 20),

                      // Upload From Gallery Button
                      _buildChoiceButton(
                        context: context,
                        icon: Icons.image_outlined,
                        label: 'Upload From Gallery',
                        description: 'Select an image from your device',
                        onPressed: _handleUploadFromGallery,
                        colors: colors,
                        textTheme: textTheme,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 48),

                // Safety disclaimer
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.informationContainer ?? colors.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: colors.primary.withOpacity(0.3),
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.shield_outlined,
                        color: colors.primary,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Your photo will be used only for crime verification.',
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Build choice button widget
  Widget _buildChoiceButton({
    required BuildContext context,
    required IconData icon,
    required String label,
    required String description,
    required VoidCallback onPressed,
    required ColorScheme colors,
    required TextTheme textTheme,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: colors.surfaceVariant,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: colors.outline.withOpacity(0.5),
              width: 2,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  size: 32,
                  color: colors.primary,
                ),
              ),

              const SizedBox(height: 16),

              // Label
              Text(
                label,
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.onBackground,
                ),
              ),

              const SizedBox(height: 8),

              // Description
              Text(
                description,
                style: textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Extension to safely access informationContainer color
extension ColorSchemeExtension on ColorScheme {
  Color? get informationContainer => null; // Fallback for older Material versions
}
