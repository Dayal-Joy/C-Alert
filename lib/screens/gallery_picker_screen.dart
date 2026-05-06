import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_exif_rotation/flutter_exif_rotation.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';

import '../services/exif_service.dart';

/// GalleryPickerScreen - Automatically launches gallery picker
///
/// Features:
/// - Auto-launches image picker on screen load
/// - EXIF orientation normalization
/// - EXIF metadata extraction (timestamp, GPS, device model)
/// - Loading indicator during processing
/// - Comprehensive error handling
/// - Permission request and handling
/// - Safe navigation and state management
class GalleryPickerScreen extends StatefulWidget {
  const GalleryPickerScreen({Key? key}) : super(key: key);

  @override
  State<GalleryPickerScreen> createState() => _GalleryPickerScreenState();
}

class _GalleryPickerScreenState extends State<GalleryPickerScreen> {
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _openGalleryPicker();
  }

  /// Open file picker automatically on screen load
  Future<void> _openGalleryPicker() async {
    try {
      debugPrint('🖼️ Opening file picker...');

      // FilePicker generally handles permissions, but we can check storage if needed.
      // However, picking a file often grants read permission to that file URI.
      
      // Request ACCESS_MEDIA_LOCATION to prevent Android from scrubbing GPS EXIF data
      final permissionStatus = await Permission.accessMediaLocation.request();
      if (permissionStatus.isDenied || permissionStatus.isPermanentlyDenied) {
        debugPrint('⚠️ Media Location permission denied. GPS metadata may be scrubbed by Android.');
      }

      // Pick image from file system using custom extensions to force file browser UI
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'heic', 'webp'],
        allowMultiple: false,
      );

      if (result == null || result.files.isEmpty) {
        debugPrint('⚠️ User cancelled file picker');
        if (mounted) {
          _showCancelledDialog();
        }
        return;
      }

      final String? originalPath = result.files.single.path;
      if (originalPath == null) {
        debugPrint('❌ File path is null');
        if (mounted) _showErrorDialog('Error', 'Selected file has no path');
        return;
      }

      debugPrint('✅ Image selected: $originalPath');

      // Process selected image
      if (mounted) {
        _processSelectedImage(originalPath);
      }
    } catch (e) {
      debugPrint('❌ Error opening file picker: $e');
      if (mounted) {
        _showErrorDialog('Gallery Error', 'Failed to open gallery: $e');
      }
    }
  }

  /// Process selected image - extract EXIF then normalize
  Future<void> _processSelectedImage(String imagePath) async {
    try {
      if (!mounted) return;

      setState(() {
        _isProcessing = true;
      });

      debugPrint('📸 Processing image: $imagePath');

      // Validate image file exists
      final File imageFile = File(imagePath);
      if (!imageFile.existsSync()) {
        debugPrint('❌ Image file not found: $imagePath');
        if (mounted) {
          setState(() {
            _isProcessing = false;
          });
          _showErrorDialog(
            'Invalid Image',
            'The selected image file was not found.',
          );
        }
        return;
      }

      // 1. Extract EXIF metadata from ORIGINAL path
      debugPrint('📊 Extracting EXIF metadata from original file...');
      final exifMap = await ExifService.readExif(imagePath);

      // Ensure source is set
      exifMap.putIfAbsent('source', () => 'gallery');
      exifMap.putIfAbsent('timestamp', () => DateTime.now().toIso8601String());

      // 2. Normalize EXIF rotation for display
      debugPrint('🔄 Normalizing EXIF rotation...');
      final rotatedImageFile = await FlutterExifRotation.rotateImage(
        path: imagePath,
      );
      final rotatedImagePath = rotatedImageFile.path;
      debugPrint('✅ EXIF rotation normalized: $rotatedImagePath');

      if (!mounted) return;

      // Navigate to preview screen
      debugPrint('🚀 Navigating to preview screen...');
      context.pushReplacement(
        '/preview',
        extra: {'imagePath': rotatedImagePath, 'rawExifMap': exifMap},
      );
    } catch (e) {
      debugPrint('❌ Error processing image: $e');
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
        _showErrorDialog('Processing Error', 'Failed to process image: $e');
      }
    }
  }

  /// Show dialog when user cancels gallery picker
  void _showCancelledDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('No Image Selected'),
        content: const Text(
          'You cancelled the image selection. Returning to report choice screen.',
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              context.go('/home');
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  /// Show error dialog
  void _showErrorDialog(String title, String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              context.go('/home');
            },
            child: const Text('Back'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Show loading indicator while processing
    if (_isProcessing) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(
                'Processing Image...',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 8),
              Text(
                'Normalizing orientation & extracting metadata',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      );
    }

    // Show loading message while opening gallery
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              'Opening Gallery...',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Select an image to continue',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
