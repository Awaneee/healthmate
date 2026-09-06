import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/aud_provider.dart';
import '../../../shared/widgets/app_card.dart';

class AudClinicianReviewQueueScreen extends StatefulWidget {
  const AudClinicianReviewQueueScreen({super.key});

  @override
  State<AudClinicianReviewQueueScreen> createState() => _AudClinicianReviewQueueScreenState();
}

class _AudClinicianReviewQueueScreenState extends State<AudClinicianReviewQueueScreen> {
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
    return _buildBody(provider);
  }

  Widget _buildBody(AudProvider provider) {
    if (provider.isLoading && provider.clinicianQueue.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.error != null && provider.clinicianQueue.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.error_outline_rounded, color: AppTheme.error, size: 48),
          const SizedBox(height: 12),
          Text(provider.error!, style: const TextStyle(color: AppTheme.textSecondary)),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () => context.read<AudProvider>().loadClinicianQueue(),
            child: const Text('Retry'),
          ),
        ]),
      );
    }

    if (provider.clinicianQueue.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => context.read<AudProvider>().loadClinicianQueue(),
        child: const SingleChildScrollView(
          physics: AlwaysScrollableScrollPhysics(),
          child: SizedBox(
            height: 300,
            child: Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.check_circle_outline_rounded, color: AppTheme.success, size: 48),
                SizedBox(height: 12),
                Text('No items in review queue', style: TextStyle(color: AppTheme.textSecondary, fontSize: 15)),
                SizedBox(height: 4),
                Text('All check-ins are up to date', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
              ]),
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => context.read<AudProvider>().loadClinicianQueue(),
      child: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: provider.clinicianQueue.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) => _buildQueueItem(context, provider.clinicianQueue[i]),
      ),
    );
  }

  Widget _buildQueueItem(BuildContext context, Map<String, dynamic> item) {
    final patientId = item['patientId']?.toString() ?? '';
    final patientName = item['patientName']?.toString() ?? 'Unknown';
    final clinicalCase = item['case'] as Map<String, dynamic>? ?? {};
    final tasks = (item['tasks'] as List<dynamic>?)?.cast<Map<String, dynamic>>() ?? [];
    final source = item['source'] as Map<String, dynamic>? ?? {};

    final lifecycle = clinicalCase['lifecycle']?.toString() ?? '';
    final tier = clinicalCase['tier']?.toString() ?? 'NONE';
    final openedAt = clinicalCase['openedAt']?.toString();
    final isLevel3 = tier == 'LEVEL_3';

    final freshness = source['freshness']?.toString() ?? '';
    final goal = source['goal']?.toString();
    final submittedAt = source['submittedAt']?.toString();

    final pendingTasks = tasks.where((t) =>
        t['deliveryStatus'] != 'ACKNOWLEDGED').length;

    return AppCard(
      onTap: patientId.isNotEmpty
          ? () => context.push('/aud/clinician/patients/$patientId')
          : null,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: (isLevel3 ? AppTheme.error : AppTheme.primary).withValues(alpha: 0.12),
            child: Text(
              patientName.isNotEmpty ? patientName[0].toUpperCase() : '?',
              style: TextStyle(fontWeight: FontWeight.w700, color: isLevel3 ? AppTheme.error : AppTheme.primary),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(patientName, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
              const SizedBox(height: 2),
              Text(_formatLifecycle(lifecycle), style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
            ]),
          ),
          if (isLevel3)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: AppTheme.error.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
              child: const Text('L3', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.error)),
            ),
          const SizedBox(width: 6),
          const Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary),
        ]),
        if (pendingTasks > 0 || goal != null || freshness.isNotEmpty) ...[
          const Divider(height: 20),
          Row(children: [
            if (pendingTasks > 0) ...[
              const Icon(Icons.assignment_late_rounded, size: 14, color: AppTheme.warning),
              const SizedBox(width: 4),
              Text('$pendingTasks task${pendingTasks == 1 ? '' : 's'} pending',
                  style: const TextStyle(fontSize: 12, color: AppTheme.warning, fontWeight: FontWeight.w500)),
              const SizedBox(width: 12),
            ],
            if (goal != null) ...[
              const Icon(Icons.flag_rounded, size: 14, color: AppTheme.primary),
              const SizedBox(width: 4),
              Text(goal, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
              const SizedBox(width: 12),
            ],
            if (freshness.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: _freshnessColor(freshness).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(freshness, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: _freshnessColor(freshness))),
              ),
            ],
          ]),
          if (submittedAt != null) ...[
            const SizedBox(height: 4),
            Text('Submitted: ${_formatDate(submittedAt)}',
                style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
          ],
          if (openedAt != null) ...[
            const SizedBox(height: 2),
            Text('Case opened: ${_formatDate(openedAt)}',
                style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
          ],
        ],
      ]),
    );
  }

  String _formatLifecycle(String lifecycle) {
    switch (lifecycle) {
      case 'NEW': return 'New case — needs review';
      case 'ACKNOWLEDGED': return 'Acknowledged';
      case 'ACTIVE': return 'Active case';
      case 'CLEARANCE_PENDING': return 'Clearance pending';
      case 'RESOLVED': return 'Resolved';
      default: return lifecycle;
    }
  }

  Color _freshnessColor(String freshness) {
    switch (freshness) {
      case 'CURRENT': return AppTheme.success;
      case 'STALE': return AppTheme.warning;
      case 'REVOKED': return AppTheme.error;
      default: return AppTheme.textSecondary;
    }
  }

  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      return '${months[dt.month - 1]} ${dt.day}';
    } catch (_) {
      return iso;
    }
  }
}
