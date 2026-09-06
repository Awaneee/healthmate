import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/aud_provider.dart';
import '../../../shared/widgets/app_card.dart';

class AudScheduleScreen extends StatefulWidget {
  const AudScheduleScreen({super.key});

  @override
  State<AudScheduleScreen> createState() => _AudScheduleScreenState();
}

class _AudScheduleScreenState extends State<AudScheduleScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AudProvider>().loadSchedule();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AudProvider>();
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(title: const Text('Schedule'), leading: const BackButton()),
      body: _buildBody(provider),
    );
  }

  Widget _buildBody(AudProvider provider) {
    if (provider.isLoading && provider.scheduleData == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.error != null && provider.scheduleData == null) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.error_outline_rounded, color: AppTheme.error, size: 48),
          const SizedBox(height: 12),
          Text(provider.error!, style: const TextStyle(color: AppTheme.textSecondary)),
          const SizedBox(height: 20),
          ElevatedButton(onPressed: () => context.read<AudProvider>().loadSchedule(), child: const Text('Retry')),
        ]),
      );
    }
    final data = provider.scheduleData;
    if (data == null) return const SizedBox.shrink();

    final state = data['state']?.toString() ?? '';
    final schedule = data['schedule'] as Map<String, dynamic>? ?? {};
    final timezone = schedule['monitoringTimezone']?.toString() ?? '';
    final periods = (data['periods'] as List<dynamic>?)
            ?.map((e) => e as Map<String, dynamic>)
            .toList() ??
        [];
    final now = DateTime.now();

    return RefreshIndicator(
      onRefresh: () => context.read<AudProvider>().loadSchedule(),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                AppCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      const Text('Schedule State', style: TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
                      _stateChip(state),
                    ]),
                    const Divider(height: 24),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      const Text('Timezone', style: TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
                      Text(timezone, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppTheme.textPrimary)),
                    ]),
                    const Divider(height: 24),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      const Text('Total Periods', style: TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
                      Text('${periods.length}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppTheme.textPrimary)),
                    ]),
                  ]),
                ),
                const SizedBox(height: 20),
                const Text('All Periods', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
                const SizedBox(height: 10),
              ]),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, i) {
                  final period = periods[periods.length - 1 - i];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _periodCard(period, now),
                  );
                },
                childCount: periods.length,
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 20)),
        ],
      ),
    );
  }

  Widget _stateChip(String state) {
    final color = state == 'ACTIVATED' ? AppTheme.success : AppTheme.warning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
      child: Text(state, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
    );
  }

  Widget _periodCard(Map<String, dynamic> period, DateTime now) {
    final startStr = period['periodStartAt']?.toString() ?? '';
    final endStr = period['periodEndAt']?.toString() ?? '';
    final openStr = period['openAt']?.toString() ?? '';
    final dueStr = period['effectiveDueAt']?.toString() ?? '';

    DateTime? start, end;
    try {
      start = DateTime.parse(startStr);
      end = DateTime.parse(endStr);
    } catch (_) {}

    Color borderColor = AppTheme.divider;
    if (start != null && end != null) {
      if (now.isAfter(start) && now.isBefore(end)) {
        borderColor = AppTheme.primary;
      } else if (now.isBefore(start)) {
        borderColor = AppTheme.textSecondary;
      }
    }

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: borderColor == AppTheme.primary ? 2 : 1),
        color: AppTheme.cardBg,
      ),
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(_formatDateRange(startStr, endStr),
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
        const SizedBox(height: 6),
        Row(children: [
          const Text('Opens: ', style: TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
          Text(_formatDate(openStr), style: const TextStyle(fontSize: 11, color: AppTheme.textPrimary)),
          const SizedBox(width: 16),
          const Text('Due: ', style: TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
          Text(_formatDate(dueStr), style: const TextStyle(fontSize: 11, color: AppTheme.textPrimary)),
        ]),
      ]),
    );
  }

  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso);
      const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${m[dt.month - 1]} ${dt.day}, ${dt.year}';
    } catch (_) {
      return iso;
    }
  }

  String _formatDateRange(String start, String end) {
    try {
      final s = DateTime.parse(start);
      final e = DateTime.parse(end);
      const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${m[s.month - 1]} ${s.day} – ${m[e.month - 1]} ${e.day}, ${e.year}';
    } catch (_) {
      return '$start – $end';
    }
  }
}
