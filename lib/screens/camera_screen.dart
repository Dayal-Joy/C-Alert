import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_exif_rotation/flutter_exif_rotation.dart';
import 'package:go_router/go_router.dart';
import 'package:image/image.dart' as img;
import 'package:permission_handler/permission_handler.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:io';
import '../services/exif_service.dart';

/// CameraScreen - Capture incident photos with full camera control
///
/// Features:
/// - Full-screen camera preview
/// - Camera permission handling
/// - Switch between front and back cameras
/// - Capture photo with EXIF normalization
/// - Extract EXIF metadata for timestamp
/// - Loading indicator during initialization
/// - Comprehensive error handling
/// - Stable state management
class CameraScreen extends StatefulWidget {
  const CameraScreen({Key? key}) : super(key: key);

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  late List<CameraDescription> _cameras;
  CameraController? _cameraController;
  int _selectedCameraIndex = 0;
  bool _isInitializing = false;
  bool _isCapturing = false;
  String? _lastPickedImagePath;
  String? _initializationError;
  FlashMode _flashMode = FlashMode.off;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  /// Initialize camera on screen load
  Future<void> _initializeCamera() async {
    try {
      setState(() {
        _isInitializing = true;
        _initializationError = null;
      });

      // Request camera permission
      final cameraPermission = await Permission.camera.request();

      if (cameraPermission.isDenied) {
        debugPrint('❌ Camera permission denied');
        if (mounted) {
          setState(() {
            _initializationError = 'Camera permission is required';
            _isInitializing = false;
          });
          _showErrorDialog(
            'Permission Denied',
            'Camera permission is required to capture photos.',
          );
        }
        return;
      }

      if (cameraPermission.isPermanentlyDenied) {
        debugPrint('🚫 Camera permission permanently denied');
        if (mounted) {
          setState(() {
            _initializationError = 'Camera permission permanently denied';
            _isInitializing = false;
          });
          _showErrorDialog(
            'Permission Permanently Denied',
            'Camera permission has been permanently denied. '
                'Please enable it in app settings.',
            isPermissionDenied: true,
          );
        }
        return;
      }

      debugPrint('✅ Camera permission granted');

      // Get available cameras
      _cameras = await availableCameras();

      if (_cameras.isEmpty) {
        debugPrint('❌ No cameras available on device');
        if (mounted) {
          setState(() {
            _initializationError = 'No camera found on this device';
            _isInitializing = false;
          });
          _showErrorDialog(
            'No Camera Found',
            'This device does not have a camera.',
          );
        }
        return;
      }

      debugPrint('📷 Available cameras: ${_cameras.length}');

      // Initialize camera controller
      await _initializeCameraController();
    } catch (e) {
      debugPrint('❌ Camera initialization error: $e');
      if (mounted) {
        setState(() {
          _initializationError = 'Failed to initialize camera: $e';
          _isInitializing = false;
        });
        _showErrorDialog(
          'Initialization Error',
          'Failed to initialize camera: $e',
        );
      }
    }
  }

  /// Initialize camera controller with selected camera
  Future<void> _initializeCameraController() async {
    try {
      final cameraDescription = _cameras[_selectedCameraIndex];

      _cameraController = CameraController(
        cameraDescription,
        ResolutionPreset.high,
        enableAudio: false,
      );

      await _cameraController!.initialize();

      // Set initial flash mode
      try {
        await _cameraController!.setFlashMode(_flashMode);
      } catch (e) {
        debugPrint('⚠️ Failed to set flash mode: $e');
      }

      debugPrint('✅ Camera controller initialized');

      if (mounted) {
        setState(() {
          _isInitializing = false;
        });
      }
    } catch (e) {
      debugPrint('❌ Camera controller initialization error: $e');
      if (mounted) {
        setState(() {
          _initializationError = 'Camera controller failed: $e';
          _isInitializing = false;
        });
        _showErrorDialog('Camera Error', 'Failed to initialize camera: $e');
      }
    }
  }

  /// Switch between front and back cameras
  Future<void> _switchCamera() async {
    if (_cameras.length < 2) {
      debugPrint('⚠️ Only one camera available');
      return;
    }

    try {
      setState(() {
        _selectedCameraIndex = (_selectedCameraIndex + 1) % _cameras.length;
      });

      await _cameraController?.dispose();
      _cameraController = null;

      await _initializeCameraController();
      debugPrint('🔄 Camera switched');
    } catch (e) {
      debugPrint('❌ Error switching camera: $e');
      _showErrorDialog('Camera Error', 'Failed to switch camera: $e');
    }
  }

  /// Toggle Flash Mode
  Future<void> _toggleFlashMode() async {
    if (_cameraController == null) return;

    // Cycle: Off -> Auto -> Always -> Torch -> Off
    FlashMode newMode;
    switch (_flashMode) {
      case FlashMode.off:
        newMode = FlashMode.auto;
        break;
      case FlashMode.auto:
        newMode = FlashMode.always;
        break;
      case FlashMode.always:
        newMode = FlashMode.torch;
        break;
      case FlashMode.torch:
        newMode = FlashMode.off;
        break;
    }

    try {
      await _cameraController!.setFlashMode(newMode);
      setState(() {
        _flashMode = newMode;
      });
      debugPrint('⚡ Flash mode set to: $newMode');
    } catch (e) {
      debugPrint('❌ Error setting flash mode: $e');
      // If torch fails (some devices), skip to off
      if (newMode == FlashMode.torch) {
        try {
          await _cameraController!.setFlashMode(FlashMode.off);
          setState(() => _flashMode = FlashMode.off);
        } catch (_) {}
      }
    }
  }

  IconData _getFlashIcon() {
    switch (_flashMode) {
      case FlashMode.off:
        return Icons.flash_off;
      case FlashMode.auto:
        return Icons.flash_auto;
      case FlashMode.always:
        return Icons.flash_on;
      case FlashMode.torch:
        return Icons.highlight;
    }
  }

  /// Capture photo from camera
  Future<void> _capturePhoto() async {
    if (_isCapturing || _cameraController == null) return;

    try {
      setState(() {
        _isCapturing = true;
      });

      debugPrint('📸 Capturing photo...');

      // 1. Capture Device Location immediately (as "Image Location")
      // This ensures we have location even if the camera hardware doesn't write EXIF
      double? currentLat;
      double? currentLng;
      try {
        final position = await Geolocator.getCurrentPosition(
          timeLimit: const Duration(seconds: 3),
        );
        currentLat = position.latitude;
        currentLng = position.longitude;
      } catch (e) {
        debugPrint('⚠️ Could not fetch location at capture time: $e');
      }

      // Take picture
      final XFile pickedFile = await _cameraController!.takePicture();
      debugPrint('✅ Photo captured: ${pickedFile.path}');

      // Normalize EXIF rotation
      final rotatedImageFile = await FlutterExifRotation.rotateImage(
        path: pickedFile.path,
      );
      final rotatedImagePath = rotatedImageFile.path;
      debugPrint('✅ EXIF rotation normalized: $rotatedImagePath');

      // Extract EXIF data (and inject manual location)
      final exifMap = await _extractExifData(
        rotatedImagePath,
        manualLat: currentLat,
        manualLng: currentLng,
      );

      if (!mounted) return;

      // Navigate to preview screen
      context.push(
        '/preview',
        extra: {'imagePath': rotatedImagePath, 'rawExifMap': exifMap},
      );
    } catch (e) {
      debugPrint('❌ Error capturing photo: $e');
      if (mounted) {
        _showErrorDialog('Capture Error', 'Failed to capture photo: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isCapturing = false;
        });
      }
    }
  }

  /// Pick an image from the gallery and navigate to preview
  Future<void> _pickFromGallery() async {
    try {
      final ImagePicker picker = ImagePicker();
      XFile? picked;

      // Try ImagePicker first (mobile). On desktop this may throw UnsupportedOperation.
      try {
        picked = await picker.pickImage(
          source: ImageSource.gallery,
          imageQuality: 85,
        );
      } catch (e) {
        // Fallback to FilePicker for desktop / unsupported platforms
        if (e is UnsupportedError || e.toString().contains('Unsupported')) {
          final result = await FilePicker.platform.pickFiles(
            type: FileType.image,
            allowMultiple: false,
          );
          if (result == null || result.files.isEmpty) return; // user cancelled
          final path = result.files.single.path;
          if (path == null) return;

          // Normalize EXIF rotation and get a stable file path
          final rotated = await FlutterExifRotation.rotateImage(path: path);
          final rotatedPath = rotated.path;

          // Save last picked path for thumbnail
          if (mounted) setState(() => _lastPickedImagePath = rotatedPath);

          final exifMap = await _extractExifData(rotatedPath);
          if (!mounted) return;

          // Navigate to preview with same extras as camera capture
          context.push(
            '/preview',
            extra: {'imagePath': rotatedPath, 'rawExifMap': exifMap},
          );
          return;
        }

        rethrow; // other errors rethrow
      }

      if (picked == null) return; // user cancelled

      // Normalize EXIF rotation and get a stable file path
      final rotated = await FlutterExifRotation.rotateImage(path: picked.path);
      final rotatedPath = rotated.path;

      // Save last picked path for thumbnail
      if (mounted) setState(() => _lastPickedImagePath = rotatedPath);

      final exifMap = await _extractExifData(rotatedPath);

      if (!mounted) return;

      // Navigate to preview with same extras as camera capture
      context.push(
        '/preview',
        extra: {'imagePath': rotatedPath, 'rawExifMap': exifMap},
      );
    } catch (e) {
      debugPrint('❌ Error picking from gallery: $e');
      if (mounted)
        _showErrorDialog('Gallery Error', 'Failed to pick image: $e');
    }
  }

  /// Extract EXIF data from image file
  /// [manualLat] and [manualLng] are optional overrides (e.g. from live capture)
  Future<Map<String, dynamic>> _extractExifData(
    String imagePath, {
    double? manualLat,
    double? manualLng,
  }) async {
    try {
      final File imageFile = File(imagePath);
      if (!imageFile.existsSync()) {
        debugPrint('⚠️ Image file not found: $imagePath');
        return {
          'timestamp': DateTime.now().toIso8601String(),
          'source': 'camera',
          if (manualLat != null) 'latitude': manualLat,
          if (manualLng != null) 'longitude': manualLng,
        };
      }

      // Use ExifService to read actual metadata including GPS
      final exifMap = await ExifService.readExif(imagePath);

      // Inject manual location if EXIF location is missing
      if (manualLat != null && manualLng != null) {
        exifMap.putIfAbsent('latitude', () => manualLat);
        exifMap.putIfAbsent('longitude', () => manualLng);
      }

      // Ensure timestamp and source are present
      exifMap.putIfAbsent('timestamp', () => DateTime.now().toIso8601String());
      exifMap.putIfAbsent(
        'source',
        () => manualLat != null ? 'camera (live)' : 'gallery',
      );

      // Add simple dimensions
      try {
        final bytes = await imageFile.readAsBytes();
        final image = img.decodeImage(bytes);
        if (image != null) {
          exifMap['width'] = image.width;
          exifMap['height'] = image.height;
        }
      } catch (_) {}

      debugPrint('📊 EXIF final map: $exifMap');
      return exifMap;
    } catch (e) {
      debugPrint('⚠️ Error extracting EXIF: $e');
      return {
        'timestamp': DateTime.now().toIso8601String(),
        'source': 'camera',
        'error': e.toString(),
        if (manualLat != null) 'latitude': manualLat,
        if (manualLng != null) 'longitude': manualLng,
      };
    }
  }

  /// Show error dialog
  void _showErrorDialog(
    String title,
    String message, {
    bool isPermissionDenied = false,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          if (isPermissionDenied)
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                openAppSettings();
              },
              child: const Text('Settings'),
            ),
          if (!isPermissionDenied)
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                context.pop();
              },
              child: const Text('Back'),
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    // Show loading indicator while initializing
    if (_isInitializing) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(
                'Initializing Camera...',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ],
          ),
        ),
      );
    }

    // Show error message if initialization failed
    if (_initializationError != null || _cameraController == null) {
      return Scaffold(
        body: Center(
          child: Text(
            _initializationError ?? 'Failed to initialize camera',
            style: Theme.of(context).textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            // Camera preview (full screen)
            CameraPreview(_cameraController!),

            // Top controls
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                color: Colors.black.withOpacity(0.3),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Back button
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => context.pop(),
                    ),

                    // Title
                    Text(
                      'Capture Photo',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    // Switch camera button
                    Row(
                      children: [
                        // Flash Toggle Button
                        IconButton(
                          icon: Icon(_getFlashIcon(), color: Colors.white),
                          onPressed: _isCapturing ? null : _toggleFlashMode,
                        ),
                        if (_cameras.length > 1)
                          IconButton(
                            icon: const Icon(
                              Icons.flip_camera_android,
                              color: Colors.white,
                            ),
                            onPressed: _isCapturing ? null : _switchCamera,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Bottom capture button
            Positioned(
              bottom: 32,
              left: 0,
              right: 0,
              child: Center(
                child: GestureDetector(
                  onTap: _isCapturing ? null : _capturePhoto,
                  child: Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(color: Colors.grey.shade700, width: 4),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: _isCapturing
                        ? const Center(
                            child: CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.grey,
                              ),
                            ),
                          )
                        : Center(
                            child: Container(
                              width: 58,
                              height: 58,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: colors.primary,
                              ),
                            ),
                          ),
                  ),
                ),
              ),
            ),

            // Gallery / thumbnail button (bottom-left)
            Positioned(
              bottom: 40,
              left: 24,
              child: GestureDetector(
                onTap: _pickFromGallery,
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: Colors.black.withOpacity(0.4),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: _lastPickedImagePath == null
                      ? const Icon(Icons.photo_library, color: Colors.white)
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(
                            File(_lastPickedImagePath!),
                            fit: BoxFit.cover,
                          ),
                        ),
                ),
              ),
            ),

            // Upload / Files button (bottom-right) - opens gallery/file picker
            Positioned(
              bottom: 40,
              right: 24,
              child: GestureDetector(
                onTap: _pickFromGallery,
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: Colors.black.withOpacity(0.4),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: const Icon(Icons.folder_open, color: Colors.white),
                ),
              ),
            ),

            // Capturing indicator overlay
            if (_isCapturing) Container(color: Colors.black.withOpacity(0.3)),
          ],
        ),
      ),
    );
  }
}
