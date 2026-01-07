import 'package:flutter/material.dart';

// Import the app screens referenced by routes
import 'screens/splash_screen.dart';
import 'screens/home_screen.dart';
// report_choice_screen removed: Report now opens camera directly
import 'screens/camera_screen.dart';
import 'screens/gallery_picker_screen.dart';
import 'screens/preview_screen.dart';
import 'screens/success_screen.dart';
import 'screens/my_reports_screen.dart';

/// Strongly-typed arguments for the preview route.
///
/// Use when navigating to '/preview' via:
/// ```dart
/// Navigator.of(context).pushNamed(
///   '/preview',
///   arguments: PreviewArgs(imagePath: path, exifData: exifMap),
/// );
/// ```
class PreviewArgs {
  final String imagePath;
  final Map<String, dynamic> exifData;

  PreviewArgs({required this.imagePath, required this.exifData});
}

/// Strongly-typed arguments for the success route.
class SuccessArgs {
  final String reportId;

  SuccessArgs({required this.reportId});
}

/// AppRouter provides a centralized onGenerateRoute handler for
/// named navigation using MaterialPageRoute. This keeps route
/// argument parsing in one place and improves safety/maintainability.
class AppRouter {
  /// onGenerateRoute should be provided to the application's
  /// `MaterialApp` as `onGenerateRoute: AppRouter.onGenerateRoute`
  ///
  /// It expects `RouteSettings.arguments` to contain either the
  /// typed arguments classes defined above (preferred) or a
  /// compatible `Map<String, dynamic>` for backward compatibility.
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final name = settings.name;
    final args = settings.arguments;

    switch (name) {
      case '/':
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const SplashScreen(),
        );

      case '/home':
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const HomeScreen(),
        );



      case '/camera':
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const CameraScreen(),
        );

      case '/gallery':
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const GalleryPickerScreen(),
        );

      case '/preview':
        // Support both a typed PreviewArgs or a Map<String, dynamic>
        if (args is PreviewArgs) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => PreviewScreen(
              imagePath: args.imagePath,
              exifData: args.exifData,
            ),
          );
        }

        if (args is Map<String, dynamic>) {
          final imagePath = args['imagePath'] as String? ?? args['path'] as String?;
          final exif = args['exifData'] as Map<String, dynamic>? ??
              args['rawExifMap'] as Map<String, dynamic>? ?? {};

          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => PreviewScreen(
              imagePath: imagePath ?? '',
              exifData: exif,
            ),
          );
        }

        // If no arguments provided, navigate but show preview with empty data.
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const PreviewScreen(imagePath: '', exifData: {}),
        );

      case '/success':
        if (args is SuccessArgs) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => SuccessScreen(reportId: args.reportId),
          );
        }

        if (args is Map<String, dynamic>) {
          final id = args['reportId'] as String? ?? args['id'] as String?;
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => SuccessScreen(reportId: id ?? ''),
          );
        }

        if (args is String) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => SuccessScreen(reportId: args),
          );
        }

        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const SuccessScreen(reportId: ''),
        );

      case '/my_reports':
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const MyReportsScreen(),
        );

      default:
        // Unknown route
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => Scaffold(
            appBar: AppBar(title: const Text('Not found')),
            body: Center(
              child: Text('No route defined for ${settings.name}'),
            ),
          ),
        );
    }
  }
}
