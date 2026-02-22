import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../providers/report_provider.dart';

/// MyReportsScreen - Displays user's submitted reports
///
/// Features:
/// - List of submitted reports with thumbnails
/// - Description preview and timestamps
/// - Authenticity scores
/// - Pull-to-refresh functionality
/// - Empty state with illustration
/// - Tap to view detailed report
class MyReportsScreen extends StatefulWidget {
  const MyReportsScreen({super.key});

  @override
  State<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends State<MyReportsScreen> {
  late final RefreshController _refreshController;

  @override
  void initState() {
    super.initState();
    _refreshController = RefreshController(initialRefresh: true);
    _loadReports();
  }

  @override
  void dispose() {
    _refreshController.dispose();
    super.dispose();
  }

  /// Load reports on initial load
  Future<void> _loadReports() async {
    try {
      if (!mounted) return;
      await context.read<ReportProvider>().refreshReports();
      _refreshController.refreshCompleted();
    } catch (e) {
      debugPrint('❌ Error loading reports: $e');
      _refreshController.refreshFailed();
    }
  }

  /// Handle pull-to-refresh
  Future<void> _onRefresh() async {
    try {
      await context.read<ReportProvider>().refreshReports();
      _refreshController.refreshCompleted();
    } catch (e) {
      debugPrint('❌ Error during refresh: $e');
      _refreshController.refreshFailed();
    }
  }

  /// Navigate to report details
  void _navigateToDetails(Report report) {
    debugPrint('👁️ Viewing report: ${report.id}');
    context.push('/report_details', extra: report);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Reports'),
        elevation: 0,
        backgroundColor: Theme.of(context).colorScheme.surface,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: Consumer<ReportProvider>(
        builder: (context, reportProvider, _) {
          // Empty state
          if (reportProvider.reports.isEmpty && !reportProvider.isRefreshing) {
            return RefreshIndicator(
              onRefresh: _onRefresh,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: SizedBox(
                  height: MediaQuery.of(context).size.height - 100,
                  child: _buildEmptyState(context),
                ),
              ),
            );
          }

          // Reports list
          return RefreshIndicator(
            onRefresh: _onRefresh,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: reportProvider.reports.length,
              itemBuilder: (context, index) {
                final report = reportProvider.reports[index];
                return _buildReportCard(context, report);
              },
            ),
          );
        },
      ),
    );
  }

  /// Build empty state widget
  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Illustration placeholder
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceVariant,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Icon(
                Icons.description_outlined,
                size: 60,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 24),
          // Empty state text
          Text(
            'No Reports Submitted Yet',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              'Your crime reports will appear here once you submit them.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 32),
          // CTA button - open camera directly
          FilledButton.icon(
            onPressed: () => context.push('/camera'),
            icon: const Icon(Icons.add),
            label: const Text('Submit Your First Report'),
          ),
        ],
      ),
    );
  }

  /// Build report list card
  Widget _buildReportCard(BuildContext context, Report report) {
    return GestureDetector(
      onTap: () => _navigateToDetails(report),
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Thumbnail
              _buildThumbnail(report),
              const SizedBox(width: 12),
              // Report details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Description preview
                    Text(
                      report.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Timestamp and status
                    Row(
                      children: [
                        // Timestamp
                        Icon(
                          Icons.access_time,
                          size: 14,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _formatTimestamp(report.timestamp),
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                        const SizedBox(width: 16),
                        // Status badge
                        _buildStatusBadge(context, report),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Authenticity score (if available)
                    if (report.authenticityScore != null)
                      _buildAuthenticityScore(context, report),
                  ],
                ),
              ),
              // Chevron
              Icon(
                Icons.chevron_right,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Build thumbnail widget
  Widget _buildThumbnail(Report report) {
    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: Theme.of(context).colorScheme.surfaceVariant,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: report.imagePath.startsWith('assets/')
            ? Image.asset(
                report.imagePath,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    const Icon(Icons.image_not_supported),
              )
            : (report.imagePath.startsWith('http')
                  ? Image.network(
                      report.imagePath,
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return Center(
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            value: loadingProgress.expectedTotalBytes != null
                                ? loadingProgress.cumulativeBytesLoaded /
                                      loadingProgress.expectedTotalBytes!
                                : null,
                          ),
                        );
                      },
                      errorBuilder: (context, error, stackTrace) =>
                          const Icon(Icons.broken_image),
                    )
                  : Image.file(
                      File(report.imagePath),
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          const Icon(Icons.image_not_supported),
                    )),
      ),
    );
  }

  /// Build status badge
  Widget _buildStatusBadge(BuildContext context, Report report) {
    final statusColor = _getStatusColor(report.status);
    final statusLabel =
        report.status[0].toUpperCase() +
        report.status.substring(1); // Capitalize first letter

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: statusColor.withOpacity(0.2),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        statusLabel,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: statusColor,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  /// Get status color
  Color _getStatusColor(String status) {
    switch (status) {
      case 'verified':
        return Colors.green;
      case 'pending':
        return Colors.amber;
      case 'closed':
        return Colors.grey;
      default:
        return Colors.blue;
    }
  }

  /// Build authenticity score widget
  Widget _buildAuthenticityScore(BuildContext context, Report report) {
    if (report.aiLabel != null) {
      final isReal = report.aiLabel == 'Real';
      return Row(
        children: [
          Icon(
            isReal ? Icons.check_circle : Icons.warning_amber_rounded,
            size: 14,
            color: isReal ? Colors.green : Colors.red,
          ),
          const SizedBox(width: 4),
          Text(
            isReal ? 'Real' : 'Modified (AI/Morphed)',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: isReal ? Colors.green : Colors.red,
            ),
          ),
        ],
      );
    }

    // Fallback for reports with only score but no label (legacy)
    final score = report.authenticityScore ?? 0.0;
    final percentage = (score * 100).toStringAsFixed(0);
    final scoreColor = score >= 0.8
        ? Colors.green
        : score >= 0.6
        ? Colors.amber
        : Colors.red;

    return Row(
      children: [
        Icon(Icons.verified_outlined, size: 14, color: scoreColor),
        const SizedBox(width: 4),
        Text(
          'Authenticity: $percentage%',
          style: Theme.of(
            context,
          ).textTheme.labelSmall?.copyWith(color: scoreColor),
        ),
      ],
    );
  }

  /// Format timestamp to readable format
  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return DateFormat('MMM dd, yyyy').format(timestamp);
    }
  }
}

/// Simple RefreshController for managing refresh state
class RefreshController {
  final bool initialRefresh;
  VoidCallback? _onRefreshCompleted;

  RefreshController({this.initialRefresh = false});

  void dispose() {
    _onRefreshCompleted = null;
  }

  void refreshCompleted() {
    _onRefreshCompleted?.call();
  }

  void refreshFailed() {
    // Handle refresh failure
  }
}
