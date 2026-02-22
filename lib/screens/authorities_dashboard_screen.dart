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
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    // Refresh reports on enter
    Future.microtask(() => context.read<ReportProvider>().refreshReports());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: colors.surfaceVariant.withOpacity(0.3),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 190,
            floating: false,
            pinned: true,
            elevation: 0,
            centerTitle: true,
            backgroundColor: colors.primary,
            title: Text(
              'Authorities Portal',
              style: textTheme.titleLarge?.copyWith(
                color: colors.onPrimary,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      colors.primary,
                      colors.primaryContainer.withOpacity(0.8),
                    ],
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 40), // Spacer for the pinned title
                    Text(
                      'Incident Management System',
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.onPrimary.withOpacity(0.7),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 40), // Space for search bar
                  ],
                ),
              ),
            ),
            actions: [
              Container(
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: const Icon(Icons.logout, color: Colors.white, size: 20),
                  onPressed: () {
                    context.read<AuthProvider>().logout();
                    context.go('/');
                  },
                ),
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(70),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Container(
                  height: 50,
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value.trim().toLowerCase();
                      });
                    },
                    decoration: InputDecoration(
                      hintText: 'Search cases...',
                      hintStyle: textTheme.bodyMedium?.copyWith(
                        color: colors.outline,
                      ),
                      prefixIcon: Icon(
                        Icons.search,
                        color: colors.primary,
                        size: 20,
                      ),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _searchQuery = '';
                                });
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // DATA LIST SECTION
          Consumer<ReportProvider>(
            builder: (context, provider, child) {
              if (provider.isRefreshing) {
                return const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              final allReports = provider.reports;
              final reports = _searchQuery.isEmpty
                  ? allReports
                  : allReports
                        .where(
                          (r) =>
                              r.caseNumber?.toLowerCase().contains(
                                _searchQuery,
                              ) ??
                              false,
                        )
                        .toList();

              if (reports.isEmpty) {
                return SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off, size: 64, color: colors.outline),
                        const SizedBox(height: 16),
                        Text(
                          _searchQuery.isEmpty
                              ? 'No reports yet'
                              : 'No cases found',
                          style: textTheme.titleMedium?.copyWith(
                            color: colors.outline,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              // Grouping logic...
              final Map<String, List<Report>> groupedReports = {};
              final List<Report> independentReports = [];
              for (var r in reports) {
                if (r.groupId != null) {
                  groupedReports.putIfAbsent(r.groupId!, () => []).add(r);
                } else {
                  independentReports.add(r);
                }
              }

              final List<dynamic> displayItems = [];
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
              displayItems.addAll(independentReports);
              displayItems.sort((a, b) {
                final DateTime timeA = a is Report
                    ? a.timestamp
                    : (a['reports'] as List<Report>).first.timestamp;
                final DateTime timeB = b is Report
                    ? b.timestamp
                    : (b['reports'] as List<Report>).first.timestamp;
                return timeB.compareTo(timeA);
              });

              return SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final item = displayItems[index];
                    if (item is Map && item['type'] == 'group') {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 20),
                        child: ReportStackItem(
                          reports: item['reports'] as List<Report>,
                        ),
                      );
                    } else {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _buildModernReportCard(
                          context,
                          item as Report,
                          colors,
                          textTheme,
                        ),
                      );
                    }
                  }, childCount: displayItems.length),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildModernReportCard(
    BuildContext context,
    Report r,
    ColorScheme colors,
    TextTheme textTheme,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => context.push('/report_details', extra: r),
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                // Image Box
                Hero(
                  tag: 'img_${r.id}',
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      image: DecorationImage(
                        image: _getImageProvider(r.imagePath),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                // Info Box
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: colors.primaryContainer.withOpacity(0.5),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'ID: ${r.caseNumber ?? 'N/A'}',
                              style: textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colors.primary,
                              ),
                            ),
                          ),
                          _buildStatusBadge(r.status, colors),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        r.description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        r.timestamp.toLocal().toString().split('.')[0],
                        style: textTheme.labelSmall?.copyWith(
                          color: colors.outline,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward_ios, size: 14, color: colors.outline),
              ],
            ),
          ),
        ),
      ),
    );
  }

  ImageProvider _getImageProvider(String path) {
    if (path.startsWith('assets/')) return AssetImage(path);
    if (path.startsWith('http')) return NetworkImage(path);
    return FileImage(File(path));
  }

  Widget _buildStatusBadge(String status, ColorScheme colors) {
    Color color = colors.outline;
    if (status == 'Critical' || status.contains('Urgent')) color = Colors.red;
    if (status == 'Resolved') color = Colors.green;
    if (status == 'Under Review') color = Colors.orange;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.5), width: 0.5),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          fontSize: 8,
          fontWeight: FontWeight.bold,
          color: color,
        ),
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
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        GestureDetector(
          onTap: () => setState(() => _isExpanded = !_isExpanded),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Bottom Layer Visuals
              if (!_isExpanded) ...[
                Positioned(
                  top: 8,
                  left: 15,
                  right: 15,
                  child: _buildStackBase(
                    colors.primaryContainer.withOpacity(0.3),
                    0.90,
                  ),
                ),
                Positioned(
                  top: 4,
                  left: 8,
                  right: 8,
                  child: _buildStackBase(
                    colors.primaryContainer.withOpacity(0.6),
                    0.95,
                  ),
                ),
              ],
              // Main Header Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: colors.primary.withOpacity(0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.auto_awesome_motion,
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Incident Cluster',
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '${widget.reports.length} matching reports linked',
                            style: textTheme.labelSmall?.copyWith(
                              color: colors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: _isExpanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 300),
                      child: const Icon(Icons.expand_more),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        AnimatedCrossFade(
          firstChild: const SizedBox(width: double.infinity),
          secondChild: Padding(
            padding: const EdgeInsets.only(top: 12, left: 20),
            child: Column(
              children: widget.reports
                  .map(
                    (r) => _buildSubReportTile(context, r, colors, textTheme),
                  )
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
      height: 70,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
    );
  }

  Widget _buildSubReportTile(
    BuildContext context,
    Report r,
    ColorScheme colors,
    TextTheme textTheme,
  ) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outline.withOpacity(0.1)),
      ),
      child: ListTile(
        onTap: () => context.push('/report_details', extra: r),
        leading: CircleAvatar(
          radius: 18,
          backgroundImage: _getImageProvider(r.imagePath),
        ),
        title: Text(
          r.caseNumber ?? 'N/A',
          style: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          r.description,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.labelSmall,
        ),
        trailing: const Icon(Icons.chevron_right, size: 16),
      ),
    );
  }

  ImageProvider _getImageProvider(String path) {
    if (path.startsWith('assets/')) return AssetImage(path);
    if (path.startsWith('http')) return NetworkImage(path);
    return FileImage(File(path));
  }
}
