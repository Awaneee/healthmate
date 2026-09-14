import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/aud_provider.dart';
import '../../../shared/widgets/app_card.dart';

class AudMonitoringScreen extends StatefulWidget {
  const AudMonitoringScreen({super.key});

  @override
  State<AudMonitoringScreen> createState() => _AudMonitoringScreenState();
}

class _AudMonitoringScreenState extends State<AudMonitoringScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AudProvider>().loadMonitoring();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AudProvider>();
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(title: const Text('Monitoring')),
      body: _buildBody(provider),
    );
  }

  Widget _buildBody(AudProvider provider) {
    if (provider.isLoading && provider.monitoringData == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.error != null && provider.monitoringData == null) {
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
              ElevatedButton(onPressed: () => context.read<AudProvider>().loadMonitoring(), child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    final data = provider.monitoringData ?? {};
    final state = data['state']?.toString() ?? 'ENGAGED';
    final optedOutAt = data['optedOutAt']?.toString();
    final cycleFrom = data['cycleTrackingFromAt']?.toString();
    final missedCycle = data['missedCycle'] as Map<String, dynamic>?;
    final reminders = (data['reminders'] as List<dynamic>? ?? [])
        .map((e) => e as Map<String, dynamic>)
        .toList();

    final isOptedOut = optedOutAt != null;

    return RefreshIndicator(
      onRefresh: () => context.read<AudProvider>().loadMonitoring(),
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildStatusCard(state, isOptedOut),
          const SizedBox(height: 16),
          if (cycleFrom != null) ...[
            _buildInfoCard(
              icon: Icons.calendar_today_rounded,
              color: AppTheme.primary,
              title: 'Monitoring Started',
              subtitle: _formatDate(cycleFrom),
            ),
            const SizedBox(height: 12),
          ],
          if (missedCycle != null) ...[
            _buildMissedCycleCard(missedCycle),
            const SizedBox(height: 12),
          ],
          if (!isOptedOut && missedCycle == null && reminders.isEmpty) ...[
            _buildOnTrackCard(),
            const SizedBox(height: 12),
          ],
          if (reminders.isNotEmpty) ...[
            _buildRemindersCard(reminders),
            const SizedBox(height: 12),
          ],
          _buildExplainerCard(),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildStatusCard(String state, bool isOptedOut) {
    final config = _stateConfig(state, isOptedOut);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [config.color.withValues(alpha: 0.15), config.color.withValues(alpha: 0.05)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: config.color.withValues(alpha: 0.3)),
      ),
      child: Column(children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: config.color.withValues(alpha: 0.15), shape: BoxShape.circle),
          child: Icon(config.icon, color: config.color, size: 32),
        ),
        const SizedBox(height: 12),
        Text(config.label, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: config.color)),
        const SizedBox(height: 6),
        Text(config.description, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
      ]),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
  }) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
          const SizedBox(height: 3),
          Text(subtitle, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
        ])),
      ]),
    );
  }

  Widget _buildOnTrackCard() {
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: AppTheme.success.withValues(alpha: 0.12), shape: BoxShape.circle),
          child: const Icon(Icons.check_circle_rounded, color: AppTheme.success, size: 22),
        ),
        const SizedBox(width: 14),
        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('On Track', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
          SizedBox(height: 4),
          Text('No missed check-in periods. Keep going!', style: TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
        ])),
      ]),
    );
  }

  Widget _buildMissedCycleCard(Map<String, dynamic> missed) {
    final start = missed['periodStartAt']?.toString();
    final due = missed['effectiveDueAt']?.toString();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.error.withValues(alpha: 0.3)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.warning_amber_rounded, color: AppTheme.error, size: 20),
          const SizedBox(width: 8),
          const Text('Missed Check-in', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.error)),
        ]),
        const SizedBox(height: 10),
        if (start != null)
          Text('Period started: ${_formatDate(start)}', style: const TextStyle(fontSize: 13, color: AppTheme.textPrimary)),
        if (due != null) ...[
          const SizedBox(height: 4),
          Text('Was due: ${_formatDate(due)}', style: const TextStyle(fontSize: 13, color: AppTheme.textPrimary)),
        ],
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => context.go('/patient/home'),
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error, foregroundColor: Colors.white),
            icon: const Icon(Icons.assignment_rounded, color: Colors.white, size: 18),
            label: const Text('Complete Check-in', style: TextStyle(color: Colors.white)),
          ),
        ),
      ]),
    );
  }

  Widget _buildRemindersCard(List<Map<String, dynamic>> reminders) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.notifications_rounded, color: AppTheme.primary, size: 20),
          SizedBox(width: 8),
          Text('Reminders', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
        ]),
        const SizedBox(height: 14),
        ...reminders.map((r) {
          final status = r['presentationStatus']?.toString() ?? '';
          final eligible = r['eligibleAt']?.toString();
          final isActive = status == 'ELIGIBLE' || status == 'PRESENTED';
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: isActive ? AppTheme.primary : AppTheme.textSecondary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  'Reminder ${r['reminderNumber'] ?? ''}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isActive ? AppTheme.textPrimary : AppTheme.textSecondary,
                  ),
                ),
                if (eligible != null)
                  Text(_formatDate(eligible), style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
              ])),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (isActive ? AppTheme.primary : AppTheme.textSecondary).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _formatStatus(status),
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: isActive ? AppTheme.primary : AppTheme.textSecondary),
                ),
              ),
            ]),
          );
        }),
      ]),
    );
  }

  Widget _buildExplainerCard() {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.info_outline_rounded, color: AppTheme.textSecondary, size: 18),
          SizedBox(width: 8),
          Text('About Monitoring', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
        ]),
        const SizedBox(height: 10),
        const Text(
          'Your recovery monitoring tracks weekly check-in engagement. Regular check-ins help your care team support you better and catch early warning signs.',
          style: TextStyle(fontSize: 13, color: AppTheme.textSecondary, height: 1.5),
        ),
      ]),
    );
  }

  _StateConfig _stateConfig(String state, bool isOptedOut) {
    if (isOptedOut) {
      return _StateConfig(
        icon: Icons.pause_circle_outline_rounded,
        color: AppTheme.textSecondary,
        label: 'Monitoring Paused',
        description: 'You have opted out of monitoring. You can re-enable this at any time.',
      );
    }
    switch (state) {
      case 'ENGAGED':
        return _StateConfig(
          icon: Icons.shield_rounded,
          color: AppTheme.success,
          label: 'Actively Engaged',
          description: 'You are keeping up with your recovery check-ins.',
        );
      case 'OVERDUE':
        return _StateConfig(
          icon: Icons.schedule_rounded,
          color: AppTheme.warning,
          label: 'Check-in Overdue',
          description: 'Your weekly check-in is overdue. Please complete it soon.',
        );
      case 'AT_RISK_OF_DISENGAGEMENT':
        return _StateConfig(
          icon: Icons.warning_amber_rounded,
          color: AppTheme.warning,
          label: 'At Risk',
          description: 'You are at risk of falling behind. Completing a check-in will help.',
        );
      case 'DISENGAGED':
        return _StateConfig(
          icon: Icons.error_outline_rounded,
          color: AppTheme.error,
          label: 'Disengaged',
          description: 'Multiple check-ins have been missed. Your care team may reach out.',
        );
      case 'RETURNED_AFTER_GAP':
        return _StateConfig(
          icon: Icons.auto_awesome_rounded,
          color: AppTheme.primary,
          label: 'Welcome Back',
          description: 'Great to see you again! You have returned after a gap.',
        );
      default:
        return _StateConfig(
          icon: Icons.monitor_heart_rounded,
          color: AppTheme.primary,
          label: 'Monitoring Active',
          description: 'Your recovery journey is being tracked.',
        );
    }
  }

  String _formatStatus(String status) {
    switch (status) {
      case 'ELIGIBLE': return 'Active';
      case 'PRESENTED': return 'Sent';
      case 'UPCOMING': return 'Upcoming';
      case 'CANCELLED': return 'Cancelled';
      default: return status;
    }
  }

  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
    } catch (_) {
      return iso;
    }
  }
}

class _StateConfig {
  final IconData icon;
  final Color color;
  final String label;
  final String description;
  const _StateConfig({required this.icon, required this.color, required this.label, required this.description});
}
