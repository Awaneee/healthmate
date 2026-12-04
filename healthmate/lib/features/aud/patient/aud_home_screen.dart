import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/aud_provider.dart';
import '../../../shared/widgets/app_card.dart';

class AudHomeScreen extends StatefulWidget {
  const AudHomeScreen({super.key});

  @override
  State<AudHomeScreen> createState() => _AudHomeScreenState();
}

class _AudHomeScreenState extends State<AudHomeScreen> {
  bool _startingCheckIn = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AudProvider>().loadHome();
      context.read<AudProvider>().loadProfile();
      context.read<AudProvider>().loadAuditCScore();
    });
  }

  Future<void> _startCheckIn() async {
    setState(() => _startingCheckIn = true);
    final result = await context.read<AudProvider>().startCheckIn();
    if (!mounted) return;
    setState(() => _startingCheckIn = false);

    if (result == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to start check-in. Is the backend running?'), backgroundColor: AppTheme.error),
      );
      return;
    }

    final availability = result['availability'] as String? ?? '';
    switch (availability) {
      case 'NOT_ACTIVATED':
      case 'UPCOMING':
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Check-in is not yet available for your current period.')),
        );
        return;
      case 'SAFETY_PAUSED':
      case 'SAFETY_REASSESSMENT_REQUIRED':
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Check-in paused — please review your safety status.'),
            backgroundColor: AppTheme.warning,
          ),
        );
        context.push('/aud/patient/safety');
        return;
      case 'OPEN':
      case 'LATE':
      case 'HISTORICAL':
        final assessment = result['assessment'] as Map<String, dynamic>?;
        final assessmentId = assessment?['assessmentId'] as String?;
        if (assessmentId != null) {
          context.push('/patient/checkin/form', extra: result);
          return;
        }
        break;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('No active check-in period found.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AudProvider>();
    return Scaffold(
      backgroundColor: AppTheme.surface,
      body: _buildBody(provider),
    );
  }

  Widget _buildBody(AudProvider provider) {
    if (provider.isLoading && provider.homeData == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.error != null && provider.homeData == null) {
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
                onPressed: () => context.read<AudProvider>().loadHome(),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }
    final data = provider.homeData;
    if (data == null) {
      return const Center(child: Text('No data available'));
    }
    return RefreshIndicator(
      onRefresh: () => context.read<AudProvider>().loadHome(),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          _buildHero(data.patientName, provider),
          Transform.translate(
            offset: const Offset(0, -34),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _buildCheckInCard(data),
                const SizedBox(height: 22),
                _buildQuickLinks(),
                const SizedBox(height: 22),
                _buildEngagementCard(data),
                const SizedBox(height: 16),
                _buildAuditCCard(provider),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHero(String name, AudProvider provider) {
    final first = name.trim().isEmpty ? 'there' : name.trim().split(' ').first;
    final hour = DateTime.now().hour;
    final greeting = hour < 12 ? 'Good morning' : hour < 17 ? 'Good afternoon' : 'Good evening';
    final now = DateTime.now();
    const weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    const months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
    final today = '${weekdays[now.weekday - 1]}, ${now.day} ${months[now.month - 1]}';

    return Container(
      padding: EdgeInsets.fromLTRB(24, MediaQuery.paddingOf(context).top + 28, 24, 62),
      decoration: const BoxDecoration(
        gradient: AppTheme.heroGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(today.toUpperCase(),
                style: TextStyle(fontSize: 11, letterSpacing: 1, fontWeight: FontWeight.w600, color: Colors.white.withValues(alpha: 0.75))),
            const SizedBox(height: 8),
            Text('$greeting,\n$first',
                style: const TextStyle(fontSize: 28, height: 1.15, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: -0.4)),
            const SizedBox(height: 8),
            Text("Here's your recovery overview.",
                style: TextStyle(fontSize: 14, color: Colors.white.withValues(alpha: 0.85))),
          ]),
        ),
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
          ),
          child: const Icon(Icons.favorite_rounded, color: Colors.white, size: 24),
        ),
      ]),
    );
  }

  Widget _buildCheckInCard(dynamic data) {
    final actionKind = data.primaryActionKind as String;
    final actionLabel = data.primaryActionLabel as String;
    final actionSupporting = data.primaryActionSupportingText as String?;
    final status = data.checkInCompletionStatus as String?;
    final period = data.checkInPeriod;

    final isSetup = actionKind == 'SETUP';
    final isSubmitted = actionKind == 'VIEW_SUBMISSION';
    final canCheckIn = actionKind == 'START_CHECK_IN' || actionKind == 'CONTINUE_CHECK_IN' ||
        actionKind == 'UPCOMING_CHECK_IN';
    final (Color accent, IconData headIcon, IconData buttonIcon, VoidCallback? onAction) = switch (actionKind) {
      'SETUP' => (AppTheme.primary, Icons.assignment_rounded, Icons.arrow_forward_rounded, () => context.go('/onboarding')),
      'VIEW_SUBMISSION' => (AppTheme.success, Icons.task_alt_rounded, Icons.history_rounded, () => context.push('/patient/checkins')),
      'SAFETY' => (AppTheme.error, Icons.shield_rounded, Icons.shield_rounded, () => context.push('/aud/patient/safety')),
      'RE_ENABLE_MONITORING' => (AppTheme.warning, Icons.pause_circle_rounded, Icons.play_arrow_rounded, () => context.push('/aud/patient/monitoring')),
      _ => (AppTheme.primary, Icons.fact_check_rounded, Icons.play_arrow_rounded, canCheckIn ? _startCheckIn : null),
    };

    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(headIcon, color: accent, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(
            isSetup ? 'Setup required' : 'Weekly check-in',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
          )),
          if (status != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: _statusColor(status).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(_titleCase(status), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _statusColor(status))),
            ),
        ]),
        if (actionSupporting != null) ...[
          const SizedBox(height: 8),
          Text(actionSupporting, style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
        ],
        if (period != null) ...[
          const SizedBox(height: 12),
          Text(
            'Period: ${_formatDate(period.displayRecallStartDate ?? period.periodStartAt)} – ${_formatDate(period.displayRecallEndDate ?? period.periodEndAt)}',
            style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
          ),
          if (period.effectiveDueAt != null) ...[
            const SizedBox(height: 4),
            Text('Due: ${_formatDate(period.effectiveDueAt!)}', style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
          ],
        ],
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _startingCheckIn ? null : onAction,
            style: isSubmitted
                ? ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.success.withValues(alpha: 0.12),
                    foregroundColor: AppTheme.success,
                  )
                : null,
            icon: _startingCheckIn
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Icon(buttonIcon),
            label: Text(_startingCheckIn ? 'Starting...' : actionLabel.isNotEmpty ? actionLabel : 'Start Check-in'),
          ),
        ),
      ]),
    );
  }

  Widget _buildEngagementCard(dynamic data) {
    final state = (data.engagementState as String).toUpperCase();
    final overdue = data.overdueDays as int?;
    final (label, color, icon, hint) = switch (state) {
      'ENGAGED' => ('On track', AppTheme.success, Icons.thumb_up_rounded, 'You are keeping up with your check-ins.'),
      'OVERDUE' => ('Check-in overdue', AppTheme.warning, Icons.schedule_rounded, 'Complete your weekly check-in to get back on track.'),
      'PAUSED' => ('Paused', AppTheme.textSecondary, Icons.pause_circle_rounded, 'Check-in timing is paused for now.'),
      _ when state.contains('DISENGAGE') => ('Needs attention', AppTheme.error, Icons.warning_amber_rounded, 'Your care team may reach out to reconnect.'),
      _ => (_titleCase(state), AppTheme.primary, Icons.info_outline_rounded, null),
    };
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
          child: Icon(icon, color: color, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Engagement', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: color)),
          if (overdue != null && overdue > 0)
            Text('$overdue day${overdue == 1 ? '' : 's'} past due', style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary))
          else if (hint != null)
            Text(hint, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
        ])),
      ]),
    );
  }

  String _titleCase(String s) => s.isEmpty
      ? s
      : s.toLowerCase().replaceAll('_', ' ').replaceFirstMapped(RegExp('^.'), (m) => m[0]!.toUpperCase());

  Widget _buildAuditCCard(AudProvider provider) {
    final score = provider.auditCScore;
    if (score == null) return const SizedBox.shrink();

    final (label, color, icon, description) = _auditCRisk(score);

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Baseline Screening Score', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
            Text('AUDIT-C — completed at onboarding', style: TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
          ])),
        ]),
        const SizedBox(height: 16),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('$score', style: TextStyle(fontSize: 40, fontWeight: FontWeight.w800, color: color)),
          const Padding(
            padding: EdgeInsets.only(bottom: 6, left: 4),
            child: Text('/ 12', style: TextStyle(fontSize: 16, color: AppTheme.textSecondary)),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
          ),
        ]),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: score / 12,
            backgroundColor: AppTheme.divider,
            color: color,
            minHeight: 7,
          ),
        ),
        const SizedBox(height: 10),
        Text(description, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary, height: 1.4)),
      ]),
    );
  }

  (String, Color, IconData, String) _auditCRisk(int score) {
    if (score <= 2) return (
      'Low Risk',
      AppTheme.success,
      Icons.verified_rounded,
      'Your screening score indicates a low-risk drinking pattern at the time of onboarding.',
    );
    if (score <= 4) return (
      'Moderate Risk',
      AppTheme.warning,
      Icons.info_outline_rounded,
      'Your score suggests a moderate-risk pattern. Regular check-ins help track any changes.',
    );
    if (score <= 7) return (
      'High Risk',
      Colors.orange,
      Icons.warning_amber_rounded,
      'Your score indicates a high-risk pattern. Your care team is monitoring your progress.',
    );
    return (
      'Very High Risk',
      AppTheme.error,
      Icons.gpp_bad_rounded,
      'Your score reflects a very high-risk pattern at onboarding. Keep up your check-ins — every one counts.',
    );
  }

  Widget _buildQuickLinks() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Quick access', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: _quickLink(Icons.sensors_rounded, 'Device', AppTheme.sensorColor, () => context.go('/patient/sensors'))),
        const SizedBox(width: 10),
        Expanded(child: _quickLink(Icons.forum_rounded, 'Chat', AppTheme.primary, () => context.go('/patient/chat'))),
        const SizedBox(width: 10),
        Expanded(child: _quickLink(Icons.history_rounded, 'History', AppTheme.secondary, () => context.push('/patient/checkins'))),
        const SizedBox(width: 10),
        Expanded(child: _quickLink(Icons.shield_rounded, 'Safety', AppTheme.error, () => context.push('/aud/patient/safety'))),
      ]),
    ]);
  }

  Widget _quickLink(IconData icon, String label, Color color, VoidCallback onTap) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(14)),
          child: Icon(icon, color: color, size: 22),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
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
