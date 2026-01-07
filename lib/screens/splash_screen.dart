import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';

/// SplashScreen - Initial app screen with permission handling and loading animation
/// 
/// Features:
/// - Centered UI with app logo and branding
/// - Material 3 design with SafeArea support
/// - SpinKitFadingCircle loading animation
/// - Automatic permission requests (Camera, Location, Storage)
/// - Permission denial handling with settings navigation
/// - Auto-navigation after permissions are granted
/// - Provider-friendly architecture for future integration
class SplashScreen extends StatefulWidget {
  const SplashScreen({Key? key}) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late bool _permissionsGranted;
  late bool _isCheckingPermissions;

  @override
  void initState() {
    super.initState();
    _permissionsGranted = false;
    _isCheckingPermissions = true;
    _initializeApp();
  }

  /// Initialize app by requesting permissions and navigating
  Future<void> _initializeApp() async {
    try {
      // Request required permissions
      await _requestPermissions();

      // Wait 2 seconds then navigate (regardless of permission status)
      await Future.delayed(const Duration(seconds: 2));

      if (mounted) {
        _navigateToNextScreen();
      }
    } catch (e) {
      debugPrint('Error during app initialization: $e');
    }
  }

  /// Request camera, location, and storage permissions
  Future<void> _requestPermissions() async {
    debugPrint('🔐 Starting permission request...');

    try {
      // Request all required permissions
      final Map<Permission, PermissionStatus> statuses = await [
        Permission.camera,
        Permission.location,
        Permission.photos,
      ].request();

      // Check if all permissions are granted
      bool allGranted = statuses.values.every(
        (status) => status.isGranted,
      );

      // Log permission status
      _logPermissionStatus(statuses);

      if (mounted) {
        setState(() {
          _permissionsGranted = allGranted;
          _isCheckingPermissions = false;
        });
      }

      // Log if any permission is denied (but don't block navigation)
      if (!allGranted) {
        debugPrint('⚠️ Some permissions were denied');
      }
    } catch (e) {
      debugPrint('❌ Permission request error: $e');
      if (mounted) {
        setState(() => _isCheckingPermissions = false);
      }
    }
  }

  /// Log permission status for debugging
  void _logPermissionStatus(Map<Permission, PermissionStatus> statuses) {
    statuses.forEach((permission, status) {
      final statusText = status.isDenied
          ? '❌ Denied'
          : status.isGranted
              ? '✅ Granted'
              : status.isPermanentlyDenied
                  ? '🚫 Permanently Denied'
                  : '⚠️ Unknown';
      debugPrint('📱 ${permission.toString()}: $statusText');
    });
  }

  /// Navigate to next screen based on authentication status
  void _navigateToNextScreen() {
    if (!mounted) return;

    final auth = context.read<AuthProvider>();
    debugPrint(
      '🚀 Navigating... (isLoggedIn: ${auth.isLoggedIn})',
    );

    if (auth.isLoggedIn) {
      context.go('/home');
    } else {
      // Not logged in -> show the start choice (Citizen / Authorities)
      context.go('/start');
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // App Logo
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: colors.errorContainer,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Icon(
                      Icons.security,
                      size: 70,
                      color: colors.error,
                    ),
                  ),

                  const SizedBox(height: 48),

                  // App Title
                  Text(
                    'C-Alert',
                    style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colors.onBackground,
                        ),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 12),

                  // App Subtitle
                  Text(
                    'Smart Crime Reporting System',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: colors.onSurfaceVariant,
                          letterSpacing: 0.5,
                        ),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 64),

                  // Loading Animation
                  SpinKitFadingCircle(
                    color: colors.primary,
                    size: 50,
                  ),

                  const SizedBox(height: 24),

                  // Status Text
                  Text(
                    _isCheckingPermissions
                        ? 'Checking Permissions...'
                        : _permissionsGranted
                            ? 'Initializing App...'
                            : 'Permission Required',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
