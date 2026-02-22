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

          // Grouping logic: group reports by group_id
          final Map<String, List<Report>> groupedReports = {};
          final List<Report> independentReports = [];

          for (var r in reports) {
            if (r.groupId != null) {
              groupedReports.putIfAbsent(r.groupId!, () => []).add(r);
            } else {
              independentReports.add(r);
            }
          }

          // Filter groups: only consider it a 'folder' if it has more than 1 report
          final List<dynamic> displayItems = [];

          // Add groups as 'Incident' items
          groupedReports.forEach((groupId, reportsInGroup) {
            if (reportsInGroup.length > 1) {
              displayItems.add({
                'type': 'group',
                'groupId': groupId,
                'reports': reportsInGroup,
              });
            } else {
              displayItems.addAll(reportsInGroup);
            }
          });

          // Add independent reports
          displayItems.addAll(independentReports);

          // Sort by latest timestamp
          displayItems.sort((a, b) {
            final DateTime timeA = a is Report
                ? a.timestamp
                : (a['reports'] as List<Report>).first.timestamp;
            final DateTime timeB = b is Report
                ? b.timestamp
                : (b['reports'] as List<Report>).first.timestamp;
            return timeB.compareTo(timeA);
          });

          return RefreshIndicator(
            onRefresh: provider.refreshReports,
            child: ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: displayItems.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final item = displayItems[index];

                if (item is Map && item['type'] == 'group') {
                  final reportsInGroup = item['reports'] as List<Report>;
                  return ReportStackItem(reports: reportsInGroup);
                } else {
                  return _buildReportTile(item as Report);
                }
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildReportTile(Report r) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: r.imagePath.isNotEmpty
            ? SizedBox(
                width: 48,
                height: 48,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: r.imagePath.startsWith('assets/')
                      ? Image.asset(
                          r.imagePath,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              const Icon(Icons.image_not_supported),
                        )
                      : (r.imagePath.startsWith('http')
                            ? Image.network(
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
                              )),
                ),
              )
            : const Icon(Icons.image),
        title: Text(
          r.description,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
        subtitle: Text(
          '${r.timestamp.toLocal().toString().split('.')[0]} · ${r.status}',
          style: const TextStyle(fontSize: 11),
        ),
        trailing: r.aiLabel != null
            ? Icon(
                Icons.verified_user,
                size: 18,
                color: r.aiLabel == 'Real' ? Colors.green : Colors.red,
              )
            : null,
        onTap: () {
          context.push('/report_details', extra: r);
        },
      ),
    );
  }
}

class ReportStackItem extends StatefulWidget {
  final List<Report> reports;
  const ReportStackItem({Key? key, required this.reports}) : super(key: key);

  @override
  State<ReportStackItem> createState() => _ReportStackItemState();
}

class _ReportStackItemState extends State<ReportStackItem> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final firstReport = widget.reports.first;

    return Column(
      children: [
        GestureDetector(
          onTap: () {
            setState(() {
              _isExpanded = !_isExpanded;
            });
          },
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Bottom Layer (Visual stack effect)
              if (!_isExpanded) ...[
                Positioned(
                  top: 8,
                  left: 12,
                  right: 12,
                  child: _buildStackBase(Colors.grey.shade300, 0.94),
                ),
                Positioned(
                  top: 4,
                  left: 6,
                  right: 6,
                  child: _buildStackBase(Colors.grey.shade200, 0.97),
                ),
              ],

              // Top layer (Main Info)
              Card(
                elevation: _isExpanded ? 4 : 2,
                margin: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: Colors.amber.shade300,
                    width: _isExpanded ? 2 : 1,
                  ),
                ),
                color: Colors.amber.shade50,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 4,
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.amber,
                      child: const Icon(Icons.layers, color: Colors.white),
                    ),
                    title: Text(
                      'Incident Cluster: ${firstReport.description}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '${widget.reports.length} People Reported This',
                      style: TextStyle(
                        color: Colors.amber.shade900,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    trailing: AnimatedRotation(
                      turns: _isExpanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 300),
                      child: Icon(
                        Icons.keyboard_arrow_down,
                        color: Colors.amber.shade900,
                        size: 28,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Sliding Content
        AnimatedCrossFade(
          firstChild: const SizedBox(height: 0, width: double.infinity),
          secondChild: Padding(
            padding: const EdgeInsets.only(top: 12, left: 12, right: 4),
            child: Column(
              children: widget.reports
                  .map((r) => _buildSubReportTile(context, r))
                  .toList(),
            ),
          ),
          crossFadeState: _isExpanded
              ? CrossFadeState.showSecond
              : CrossFadeState.showFirst,
          duration: const Duration(milliseconds: 300),
        ),
      ],
    );
  }

  Widget _buildStackBase(Color color, double scale) {
    return Container(
      height: 80,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
    );
  }

  Widget _buildSubReportTile(BuildContext context, Report r) {
    return Card(
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: r.imagePath.isNotEmpty
              ? (r.imagePath.startsWith('assets/')
                    ? Image.asset(
                        r.imagePath,
                        width: 44,
                        height: 44,
                        fit: BoxFit.cover,
                      )
                    : (r.imagePath.startsWith('http')
                          ? Image.network(
                              r.imagePath,
                              width: 44,
                              height: 44,
                              fit: BoxFit.cover,
                            )
                          : Image.file(
                              File(r.imagePath),
                              width: 44,
                              height: 44,
                              fit: BoxFit.cover,
                            )))
              : const Icon(Icons.image, size: 24),
        ),
        title: Text(
          r.description,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
        subtitle: Text(
          'Reported at: ${r.timestamp.toLocal().toString().split(' ')[1].substring(0, 5)}',
          style: const TextStyle(fontSize: 11),
        ),
        trailing: const Icon(Icons.chevron_right, size: 18),
        onTap: () {
          context.push('/report_details', extra: r);
        },
      ),
    );
  }
}
