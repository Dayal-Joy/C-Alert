import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/report_provider.dart';
import '../providers/auth_provider.dart';
import 'package:go_router/go_router.dart';

/// AuthoritiesDashboardScreen - shows all reports submitted by citizens
class AuthoritiesDashboardScreen extends StatefulWidget {
  const AuthoritiesDashboardScreen({Key? key}) : super(key: key);

  @override
  State<AuthoritiesDashboardScreen> createState() =>
      _AuthoritiesDashboardScreenState();
}

class _AuthoritiesDashboardScreenState
    extends State<AuthoritiesDashboardScreen> {
  @override
  void initState() {
    super.initState();
    // Refresh reports on enter
    Future.microtask(() => context.read<ReportProvider>().refreshReports());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Authorities Dashboard'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              context.read<AuthProvider>().logout();
              context.go('/start');
            },
          ),
        ],
      ),
      body: Consumer<ReportProvider>(
        builder: (context, provider, child) {
          if (provider.isRefreshing) {
            return const Center(child: CircularProgressIndicator());
          }

          final reports = provider.reports;
          if (reports.isEmpty) {
            return Center(
              child: Text(
                'No reports yet',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: provider.refreshReports,
            child: ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: reports.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final r = reports[index];
                return Card(
                  elevation: 2,
                  child: ListTile(
                    leading: r.imagePath.isNotEmpty
                        ? SizedBox(
                            width: 56,
                            height: 56,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: r.imagePath.startsWith('assets/')
                                  ? Image.asset(
                                      r.imagePath,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) =>
                                          const Icon(Icons.image_not_supported),
                                    )
                                  : Image.file(
                                      File(r.imagePath),
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) =>
                                          const Icon(Icons.image_not_supported),
                                    ),
                            ),
                          )
                        : const Icon(Icons.image),
                    title: Text(
                      r.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      '${r.timestamp.toLocal()} · ${r.status.toUpperCase()}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (r.aiLabel != null)
                          Text(
                            r.aiLabel == 'Real'
                                ? 'Real'
                                : 'Modified (AI/Morphed)',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              color: r.aiLabel == 'Real'
                                  ? Colors.green
                                  : Colors.red,
                            ),
                          )
                        else if (r.authenticityScore != null)
                          Text(
                            '${(r.authenticityScore! * 100).toStringAsFixed(0)}%',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        const SizedBox(height: 4),
                        Text(
                          r.isAnonymous ? 'Anonymous' : 'Named',
                          style: const TextStyle(fontSize: 11),
                        ),
                      ],
                    ),
                    onTap: () {
                      // Navigate to report details with the Report object
                      context.push('/report_details', extra: r);
                    },
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
