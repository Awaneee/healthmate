import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/aud_provider.dart';
import '../../../shared/widgets/app_card.dart';

class AudClinicianScreen extends StatefulWidget {
  const AudClinicianScreen({super.key});

  @override
  State<AudClinicianScreen> createState() => _AudClinicianScreenState();
}

class _AudClinicianScreenState extends State<AudClinicianScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AudProvider>().loadClinicianQueue();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AudProvider>();
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        title: const Text('Review Queue'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            onPressed: () async {
              await context.read<AudProvider>().signOut();
              if (context.mounted) context.go('/aud');
            },
          ),
        ],
      ),
      body: _buildBody(provider),
    );
  }

  Widget _buildBody(AudProvider provider) {
    if (provider.isLoading) return const Center(child: CircularProgressIndicator());
    if (provider.error != null && provider.clinicianQueue.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, color: AppTheme.error, size: 48),
              const SizedBox(height: 12),
              Text(provider.error!, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.textSecondary)),
              const SizedBox(height: 20),
              ElevatedButton(onPressed: () => context.read<AudProvider>().loadClinicianQueue(), child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    final session = provider.session;
    return RefreshIndicator(
      onRefresh: () => context.read<AudProvider>().loadClinicianQueue(),
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: _buildHeader(session?.user.name ?? 'Clinician'),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: provider.clinicianQueue.isEmpty
                ? const SliverToBoxAdapter(
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.only(top: 60),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.assignment_turned_in_rounded, size: 56, color: AppTheme.success),
                            SizedBox(height: 12),
                            Text('Queue is empty', style: TextStyle(fontSize: 16, color: AppTheme.textSecondary)),
                          ],
                        ),
                      ),
                    ),
                  )
                : SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, i) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _buildQueueItem(provider.clinicianQueue[i]),
                      ),
                      childCount: provider.clinicianQueue.length,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(String name) {
    final first = name.split(' ').first;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.primary, AppTheme.primaryDark],
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Hello, $first', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white)),
        const SizedBox(height: 4),
        const Text('Assessments awaiting your review.', style: TextStyle(fontSize: 14, color: Colors.white70)),
      ]),
    );
  }

  Widget _buildQueueItem(Map<String, dynamic> item) {
    final patientName = item['patientName']?.toString() ?? 'Unknown Patient';
    final status = item['status']?.toString() ?? '';
    final dueAt = item['dueAt']?.toString() ?? item['dueDate']?.toString();
    final caseId = item['caseId']?.toString() ?? item['reviewId']?.toString() ?? '';

    return AppCard(
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Review detail coming soon')),
        );
      },
      padding: const EdgeInsets.all(16),
      child: Row(children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: AppTheme.primary.withValues(alpha: 0.12),
          child: Text(
            patientName.isNotEmpty ? patientName[0].toUpperCase() : '?',
            style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.primary),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(patientName, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
          if (caseId.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text('Case: $caseId', style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
          ],
          if (dueAt != null) ...[
            const SizedBox(height: 2),
            Text('Due: ${_formatDate(dueAt)}', style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
          ],
        ])),
        const SizedBox(width: 8),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          if (status.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: _statusColor(status).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(status, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: _statusColor(status))),
            ),
          const SizedBox(height: 4),
          const Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary, size: 18),
        ]),
      ]),
    );
  }

  Color _statusColor(String status) {
    final s = status.toLowerCase();
    if (s.contains('pending') || s.contains('await')) return AppTheme.warning;
    if (s.contains('review')) return AppTheme.primary;
    if (s.contains('complete') || s.contains('done')) return AppTheme.success;
    return AppTheme.textSecondary;
  }

  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso);
      const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
    } catch (_) {
      return iso;
    }
  }
}
