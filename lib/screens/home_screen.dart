import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../widgets/heatmap_widget.dart';

/// HomeScreen - Main dashboard of the C-Alert app
///
/// Features:
/// - AppBar with title and police badge icon
/// - Two main action buttons: Report Incident & My Reports
/// - Floating help button for app information
/// - Responsive layout with SafeArea
/// - Smooth tap animations (InkWell ripple effects)
/// - Provider-friendly architecture for future user data integration
class HomeScreen extends StatelessWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Size screenSize = MediaQuery.of(context).size;

    return Scaffold(
      // AppBar with police badge icon
      appBar: AppBar(
        title: const Text(
          'C-Alert',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        elevation: 2,
        actions: [
          // Police badge icon on the right
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Container(
              decoration: BoxDecoration(
                color: colors.errorContainer,
                borderRadius: BorderRadius.circular(50),
              ),
              child: Icon(Icons.security, color: colors.error),
            ),
          ),
        ],
      ),

      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24.0,
                      vertical: 32.0,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Welcome Header
                        Text(
                          'Welcome Back!',
                          style: textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colors.onBackground,
                          ),
                          textAlign: TextAlign.center,
                        ),

                        const SizedBox(height: 12),

                        // Subtitle
                        Text(
                          'Help keep your community safe',
                          style: textTheme.bodyLarge?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),

                        const SizedBox(height: 64),

                        // Report an Incident Button
                        _buildMainActionButton(
                          context: context,
                          icon: Icons.camera_alt,
                          label: 'Report an Incident',
                          subtitle: 'Document and submit a crime report',
                          onPressed: () {
                            debugPrint('🎥 Opening Camera for Report...');
                            context.push('/camera');
                          },
                          isPrimary: true,
                          colors: colors,
                          textTheme: textTheme,
                        ),

                        const SizedBox(height: 20),

                        // My Reports Button
                        _buildMainActionButton(
                          context: context,
                          icon: Icons.list_alt,
                          label: 'My Reports',
                          subtitle: 'View your submitted reports',
                          onPressed: () {
                            debugPrint('📋 Navigating to My Reports...');
                            context.push('/my_reports');
                          },
                          isPrimary: false,
                          colors: colors,
                          textTheme: textTheme,
                        ),

                        const SizedBox(height: 32),

                        // Section Title
                        Text(
                          'Live Activity Map',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Embedded Heatmap Widget
                        const HeatmapWidget(height: 300),

                        const SizedBox(height: 24),

                        const Spacer(), // Use spacer to push bottom content if there is space

                        const SizedBox(height: 40),

                        // Additional Info (Placeholder for future user integration)
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: colors.surfaceVariant,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.info_outline, color: colors.primary),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Your reports help authorities prevent crimes',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: colors.onSurfaceVariant,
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
          },
        ),
      ),

      // Floating Help Button
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          _showInfoDialog(context, colors, textTheme);
        },
        tooltip: 'App Information',
        child: const Icon(Icons.help_outline),
      ),
    );
  }

  /// Build main action buttons with icon, label, and subtitle
  Widget _buildMainActionButton({
    required BuildContext context,
    required IconData icon,
    required String label,
    required String subtitle,
    required VoidCallback onPressed,
    required bool isPrimary,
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
            color: isPrimary ? colors.primary : colors.surfaceVariant,
            borderRadius: BorderRadius.circular(16),
            border: isPrimary
                ? null
                : Border.all(color: colors.outline, width: 2),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Icon
              Icon(
                icon,
                size: 48,
                color: isPrimary ? colors.onPrimary : colors.onSurfaceVariant,
              ),

              const SizedBox(height: 16),

              // Label
              Text(
                label,
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: isPrimary ? colors.onPrimary : colors.onBackground,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 8),

              // Subtitle
              Text(
                subtitle,
                style: textTheme.bodySmall?.copyWith(
                  color: isPrimary
                      ? colors.onPrimary.withOpacity(0.8)
                      : colors.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Show info dialog about the app
  void _showInfoDialog(
    BuildContext context,
    ColorScheme colors,
    TextTheme textTheme,
  ) {
    showDialog(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.info, color: colors.primary),
            const SizedBox(width: 12),
            const Text('About C-Alert'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Smart Crime Reporting System',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: colors.primary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'C-Alert is a community-driven platform that enables citizens to report crimes '
              'directly to authorities with photos, location data, and detailed descriptions.',
              style: textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Key Features:',
                    style: textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildFeatureItem(
                    '📸 Capture incident photos and videos',
                    colors,
                    textTheme,
                  ),
                  _buildFeatureItem(
                    '📍 Include location data automatically',
                    colors,
                    textTheme,
                  ),
                  _buildFeatureItem(
                    '📋 Track all your submitted reports',
                    colors,
                    textTheme,
                  ),
                  _buildFeatureItem(
                    '🔒 Your privacy is protected',
                    colors,
                    textTheme,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  /// Build individual feature item for info dialog
  Widget _buildFeatureItem(
    String text,
    ColorScheme colors,
    TextTheme textTheme,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Text(
        text,
        style: textTheme.bodySmall?.copyWith(color: colors.onPrimaryContainer),
      ),
    );
  }
}
