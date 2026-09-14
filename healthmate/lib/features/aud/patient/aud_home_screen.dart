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
      case 'UPCOMING':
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go('/patient/checkins'),
        backgroundColor: AppTheme.primary,
        icon: const Icon(Icons.assignment_rounded, color: Colors.white),
        label: const Text('Check-in History', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
      ),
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
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
        children: [
          _buildGreeting(data.patientName),
          const SizedBox(height: 20),
          _buildCheckInCard(data),
          const SizedBox(height: 16),
          _buildEngagementCard(data),
          const SizedBox(height: 16),
          _buildAuditCCard(provider),
          const SizedBox(height: 16),
          _buildQuickLinks(),
        ],
      ),
    );
  }

  Widget _buildGreeting(String name) {
    final first = name.split(' ').first;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(
        'Hello, $first',
        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
      ),
      const SizedBox(height: 4),
      const Text("Here's your recovery overview.", style: TextStyle(fontSize: 14, color: AppTheme.textSecondary)),
    ]);
  }

  Widget _buildCheckInCard(dynamic data) {
    final actionKind = data.primaryActionKind as String;
    final actionLabel = data.primaryActionLabel as String;
    final actionSupporting = data.primaryActionSupportingText as String?;
    final status = data.checkInCompletionStatus as String?;
    final period = data.checkInPeriod;

    final isSetup = actionKind == 'SETUP';
    final canCheckIn = actionKind == 'CHECK_IN' || actionKind == 'LATE_CHECK_IN' ||
        actionKind == 'START_CHECK_IN' || actionKind == 'CONTINUE_CHECK_IN' ||
        actionKind == 'UPCOMING_CHECK_IN';

    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: (canCheckIn ? AppTheme.success : isSetup ? AppTheme.primary : AppTheme.warning).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              isSetup ? Icons.settings_rounded : canCheckIn ? Icons.check_circle_outline_rounded : Icons.schedule_rounded,
              color: canCheckIn ? AppTheme.success : isSetup ? AppTheme.primary : AppTheme.warning,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(
            isSetup ? 'Setup Required' : 'Weekly Check-in',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
          )),
          if (status != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: _statusColor(status).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(status, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: _statusColor(status))),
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
            onPressed: _startingCheckIn ? null : (canCheckIn ? _startCheckIn : null),
            style: canCheckIn ? null : ElevatedButton.styleFrom(
              backgroundColor: isSetup ? AppTheme.primary : Colors.grey.shade400,
              foregroundColor: Colors.white,
            ),
            icon: _startingCheckIn
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Icon(isSetup ? Icons.settings_rounded : Icons.play_arrow_rounded),
            label: Text(_startingCheckIn ? 'Starting...' : actionLabel.isNotEmpty ? actionLabel : 'Start Check-in'),
          ),
        ),
      ]),
    );
  }

  Widget _buildEngagementCard(dynamic data) {
    final state = data.engagementState as String;
    final overdue = data.overdueDays as int?;
    final isDisengaged = state.toLowerCase().contains('disengage');
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: (isDisengaged ? AppTheme.error : AppTheme.success).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            isDisengaged ? Icons.warning_amber_rounded : Icons.thumb_up_rounded,
            color: isDisengaged ? AppTheme.error : AppTheme.success,
            size: 20,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Engagement', style: TextStyle(fontSize: 14, color: AppTheme.textSecondary)),
          const SizedBox(height: 2),
          Text(state, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: isDisengaged ? AppTheme.error : AppTheme.success)),
          if (overdue != null && overdue > 0) ...[
            const SizedBox(height: 2),
            Text('$overdue day${overdue == 1 ? '' : 's'} overdue', style: const TextStyle(fontSize: 12, color: AppTheme.error)),
          ],
        ])),
      ]),
    );
  }

  Widget _buildAuditCCard(AudProvider provider) {
    final profile = provider.profileData;
    if (profile == null) return const SizedBox.shrink();

    final rawScore = profile['auditCScore'];
    if (rawScore == null) return const SizedBox.shrink();
    final score = (rawScore as num).toInt();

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
      const Text('Quick Access', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: _quickLink(Icons.monitor_heart_outlined, 'Monitoring', AppTheme.secondary, () => context.push('/aud/patient/monitoring'))),
        const SizedBox(width: 12),
        Expanded(child: _quickLink(Icons.support_agent_rounded, 'Support', AppTheme.accent, () => context.push('/aud/patient/support'))),
        const SizedBox(width: 12),
        Expanded(child: _quickLink(Icons.security_rounded, 'Safety', AppTheme.error, () => context.push('/aud/patient/safety'))),
      ]),
    ]);
  }

  Widget _quickLink(IconData icon, String label, Color color, VoidCallback onTap) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
          child: Icon(icon, color: color, size: 22),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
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
