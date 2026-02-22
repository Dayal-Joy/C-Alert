import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';

/// StartChoiceScreen - choose between Citizens and Authorities
/// After choosing, the user is forwarded to the shared Login screen
class StartChoiceScreen extends StatelessWidget {
  const StartChoiceScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.security, size: 64, color: colors.primary),
                const SizedBox(height: 16),
                Text(
                  'C-Alert',
                  style: textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colors.primary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Who are you reporting as?',
                  style: textTheme.bodyLarge?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 48),

                _buildChoiceButton(
                  context: context,
                  icon: Icons.person_outline,
                  label: 'Citizen',
                  subtitle: 'Report an incident as a resident',
                  onPressed: () {
                    context.read<AuthProvider>().loginAsGuest();
                    context.go('/home');
                  },
                  isPrimary: true,
                  colors: colors,
                  textTheme: textTheme,
                ),

                const SizedBox(height: 20),

                _buildChoiceButton(
                  context: context,
                  icon: Icons.admin_panel_settings_outlined,
                  label: 'Authorities',
                  subtitle: 'Manage and review reports',
                  onPressed: () {
                    context.go('/login', extra: {'role': 'authority'});
                  },
                  isPrimary: false,
                  colors: colors,
                  textTheme: textTheme,
                ),

                const SizedBox(height: 40),
                Text(
                  'Your contribution helps keep the community safe.',
                  style: textTheme.bodySmall?.copyWith(color: colors.outline),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChoiceButton({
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
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: isPrimary ? colors.primary : colors.surfaceVariant,
            borderRadius: BorderRadius.circular(20),
            border: isPrimary
                ? null
                : Border.all(color: colors.outline.withOpacity(0.5), width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isPrimary
                      ? colors.onPrimary.withOpacity(0.2)
                      : colors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  size: 32,
                  color: isPrimary ? colors.onPrimary : colors.primary,
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: isPrimary
                            ? colors.onPrimary
                            : colors.onBackground,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: isPrimary
                            ? colors.onPrimary.withOpacity(0.8)
                            : colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: isPrimary
                    ? colors.onPrimary.withOpacity(0.5)
                    : colors.onSurfaceVariant.withOpacity(0.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
