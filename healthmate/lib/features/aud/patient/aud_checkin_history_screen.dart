import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/aud_provider.dart';
import '../../../models/aud_models.dart';
import '../../../shared/widgets/app_card.dart';

class AudCheckInHistoryScreen extends StatefulWidget {
  const AudCheckInHistoryScreen({super.key});

  @override
  State<AudCheckInHistoryScreen> createState() => _AudCheckInHistoryScreenState();
}

class _AudCheckInHistoryScreenState extends State<AudCheckInHistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AudProvider>().loadCheckInHistory();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AudProvider>();
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(title: const Text('Check-in History')),
      body: _buildBody(provider),
    );
  }

  Widget _buildBody(AudProvider provider) {
    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.error != null && provider.checkInHistory.isEmpty) {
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
              ElevatedButton(
                onPressed: () => context.read<AudProvider>().loadCheckInHistory(),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }
    if (provider.checkInHistory.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.assignment_outlined, size: 56, color: AppTheme.textSecondary),
            SizedBox(height: 12),
            Text('No check-ins yet', style: TextStyle(fontSize: 16, color: AppTheme.textSecondary)),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: () => context.read<AudProvider>().loadCheckInHistory(),
      child: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: provider.checkInHistory.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, i) => _buildItem(provider.checkInHistory[i]),
      ),
    );
  }

  Widget _buildItem(AudCheckInHistoryItem item) {
    final status = item.completionStatus ?? 'pending';
    final canTap = item.assessmentId != null;
    return AppCard(
      onTap: canTap ? () => context.go('/aud/patient/checkin/${item.assessmentId}') : null,
      padding: const EdgeInsets.all(16),
      child: Row(children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: _statusColor(status).withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(_statusIcon(status), color: _statusColor(status), size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
            '${_formatDate(item.period.displayRecallStartDate ?? item.period.periodStartAt)} – ${_formatDate(item.period.displayRecallEndDate ?? item.period.periodEndAt)}',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
          ),
          const SizedBox(height: 4),
          if (item.submittedAt != null)
            Text('Submitted: ${_formatDate(item.submittedAt!)}', style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
          if (item.hasDraft)
            const Text('Draft saved', style: TextStyle(fontSize: 12, color: AppTheme.warning, fontWeight: FontWeight.w500)),
        ])),
        const SizedBox(width: 10),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: _statusColor(status).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(status, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: _statusColor(status))),
          ),
          if (canTap) ...[
            const SizedBox(height: 6),
            const Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary, size: 18),
          ],
        ]),
      ]),
    );
  }

  Color _statusColor(String status) {
    final s = status.toLowerCase();
    if (s.contains('complete') || s.contains('submitted')) return AppTheme.success;
    if (s.contains('draft') || s.contains('partial')) return AppTheme.warning;
    if (s.contains('miss') || s.contains('overdue')) return AppTheme.error;
    return AppTheme.primary;
  }

  IconData _statusIcon(String status) {
    final s = status.toLowerCase();
    if (s.contains('complete') || s.contains('submitted')) return Icons.check_circle_rounded;
    if (s.contains('draft')) return Icons.edit_note_rounded;
    if (s.contains('miss') || s.contains('overdue')) return Icons.cancel_outlined;
    return Icons.radio_button_unchecked_rounded;
  }

  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso);
      const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${months[dt.month - 1]} ${dt.day}';
    } catch (_) {
      return iso;
    }
  }
}
