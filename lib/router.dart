import 'package:go_router/go_router.dart';
import 'screens/splash_screen.dart';
import 'screens/home_screen.dart';
import 'screens/start_choice_screen.dart';
import 'screens/login_screen.dart';
import 'screens/authorities_dashboard_screen.dart';
import 'screens/camera_screen.dart';
import 'screens/gallery_picker_screen.dart';
import 'screens/preview_screen.dart';
import 'screens/success_screen.dart';
import 'screens/my_reports_screen.dart';
import 'screens/report_details_screen.dart';
import 'screens/heatmap_screen.dart';
import 'providers/report_provider.dart';

final GoRouter router = GoRouter(
  routes: [
    GoRoute(path: '/', builder: (context, state) => const SplashScreen()),
    GoRoute(
      path: '/start',
      builder: (context, state) => const StartChoiceScreen(),
    ),
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
    GoRoute(
      path: '/authorities_dashboard',
      builder: (context, state) => const AuthoritiesDashboardScreen(),
    ),
    // '/report_choice' removed: 'Report' now opens camera directly
    GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
    GoRoute(
      path: '/heatmap',
      builder: (context, state) => const HeatmapScreen(),
    ),
    GoRoute(path: '/camera', builder: (context, state) => const CameraScreen()),
    GoRoute(
      path: '/gallery',
      builder: (context, state) => const GalleryPickerScreen(),
    ),
    GoRoute(
      path: '/preview',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>;
        return PreviewScreen(
          imagePath: extra['imagePath'] as String,
          exifData: extra['rawExifMap'] as Map<String, dynamic>,
        );
      },
    ),
    GoRoute(
      path: '/success',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>;
        return SuccessScreen(reportId: extra['reportId'] as String);
      },
    ),
    GoRoute(
      path: '/my_reports',
      builder: (context, state) => const MyReportsScreen(),
    ),
    GoRoute(
      path: '/report_details',
      builder: (context, state) {
        final report = state.extra as Report;
        return ReportDetailsScreen(report: report);
      },
    ),
  ],
);
