import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/aud_provider.dart';
import '../../../shared/widgets/app_card.dart';

class AudClinicianEngagementScreen extends StatefulWidget {
  const AudClinicianEngagementScreen({super.key});

  @override
  State<AudClinicianEngagementScreen> createState() => _AudClinicianEngagementScreenState();
}

class _AudClinicianEngagementScreenState extends State<AudClinicianEngagementScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AudProvider>().loadClinicianEngagement();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AudProvider>();
    return _buildBody(provider);
  }

  Widget _buildBody(AudProvider provider) {
    if (provider.isLoading && provider.clinicianEngagement.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.error != null && provider.clinicianEngagement.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.error_outline_rounded, color: AppTheme.error, size: 48),
          const SizedBox(height: 12),
          Text(provider.error!, style: const TextStyle(color: AppTheme.textSecondary)),
          const SizedBox(height: 20),
          ElevatedButton(onPressed: () => context.read<AudProvider>().loadClinicianEngagement(), child: const Text('Retry')),
        ]),
      );
    }

    if (provider.clinicianEngagement.isEmpty) {
      return const Center(child: Text('No engagement cases', style: TextStyle(color: AppTheme.textSecondary)));
    }

    return RefreshIndicator(
      onRefresh: () => context.read<AudProvider>().loadClinicianEngagement(),
      child: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: provider.clinicianEngagement.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) => _buildItem(provider.clinicianEngagement[i]),
      ),
    );
  }

  Widget _buildItem(Map<String, dynamic> item) {
    final name = item['patientName']?.toString() ?? 'Unknown';
    final state = item['engagementState']?.toString() ?? '';
    final daysOverdue = item['daysOverdue'] as int?;
    final missedCycle = item['missedCycle'] as Map<String, dynamic>?;
    final reminders = (item['reminders'] as List<dynamic>?)?.length ?? 0;

    final stateColor = state.contains('DISENGAGED')
        ? AppTheme.error
        : state.contains('AT_RISK')
            ? AppTheme.warning
            : AppTheme.textSecondary;

    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppTheme.primary.withValues(alpha: 0.12),
            child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?',
                style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.primary, fontSize: 13)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
              const SizedBox(height: 2),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: stateColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
                child: Text(state.replaceAll('_', ' '), style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: stateColor)),
              ),
            ]),
          ),
          if (daysOverdue != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: AppTheme.error.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
              child: Text('${daysOverdue}d', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.error)),
            ),
        ]),
        if (missedCycle != null) ...[
          const SizedBox(height: 10),
          const Divider(height: 1),
          const SizedBox(height: 10),
          Row(children: [
            const Icon(Icons.calendar_today_rounded, size: 13, color: AppTheme.textSecondary),
            const SizedBox(width: 6),
            Text('Missed: ${_formatDateRange(missedCycle['periodStartAt']?.toString() ?? '', missedCycle['periodEndAt']?.toString() ?? '')}',
                style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
          ]),
        ],
        if (reminders > 0) ...[
          const SizedBox(height: 6),
          Row(children: [
            const Icon(Icons.notifications_rounded, size: 13, color: AppTheme.textSecondary),
            const SizedBox(width: 6),
            Text('$reminders reminder${reminders > 1 ? 's' : ''} sent', style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
          ]),
        ],
      ]),
    );
  }

  String _formatDateRange(String start, String end) {
    try {
      final s = DateTime.parse(start);
      final e = DateTime.parse(end);
      const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${m[s.month - 1]} ${s.day} – ${m[e.month - 1]} ${e.day}';
    } catch (_) {
      return '$start – $end';
    }
  }
}
