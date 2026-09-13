import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/aud_provider.dart';
import '../../../shared/widgets/app_card.dart';

class AudSafetyScreen extends StatefulWidget {
  const AudSafetyScreen({super.key});

  @override
  State<AudSafetyScreen> createState() => _AudSafetyScreenState();
}

class _AudSafetyScreenState extends State<AudSafetyScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AudProvider>().loadSafety();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AudProvider>();
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(title: const Text('Safety Status')),
      body: _buildBody(provider),
    );
  }

  Widget _buildBody(AudProvider provider) {
    if (provider.isLoading && provider.safetyData == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.error != null && provider.safetyData == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, color: AppTheme.error, size: 48),
              const SizedBox(height: 12),
              Text(provider.error!, style: const TextStyle(color: AppTheme.textSecondary), textAlign: TextAlign.center),
              const SizedBox(height: 20),
              ElevatedButton(onPressed: () => context.read<AudProvider>().loadSafety(), child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    final data = provider.safetyData ?? {};
    final safetyState = data['safetyState']?.toString() ?? 'MONITORING_AVAILABLE';
    final handoffStatus = data['handoffStatus']?.toString() ?? 'NONE';
    final goalChangeAllowed = data['goalChangeAllowed'] as bool? ?? true;
    final reassessmentDueAt = data['reassessmentDueAt']?.toString();
    final routeAvailability = data['routeAvailability']?.toString() ?? 'NOT_REQUIRED';
    final interventions = (data['allowedSubjectiveInterventions'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        [];
    final patientActions = (data['patientRouteActions'] as List<dynamic>? ?? [])
        .map((e) => e as Map<String, dynamic>)
        .toList();

    final isNormal = safetyState == 'MONITORING_AVAILABLE';
    final isRestricted = safetyState.contains('RESTRICTED') || safetyState.contains('ESCALATED');

    return RefreshIndicator(
      onRefresh: () => context.read<AudProvider>().loadSafety(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          _buildStatusHero(safetyState, isNormal, isRestricted),
          const SizedBox(height: 20),
          if (isNormal) ...[
            _buildSafeCard(),
            const SizedBox(height: 16),
          ],
          _buildDetailsCard(
            handoffStatus: handoffStatus,
            goalChangeAllowed: goalChangeAllowed,
            reassessmentDueAt: reassessmentDueAt,
            routeAvailability: routeAvailability,
          ),
          if (interventions.isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildInterventionsCard(interventions),
          ],
          if (patientActions.isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildActionsCard(patientActions),
          ],
          const SizedBox(height: 16),
          _buildCrisisCard(),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildStatusHero(String state, bool isNormal, bool isRestricted) {
    final color = isNormal
        ? AppTheme.success
        : isRestricted
            ? AppTheme.error
            : AppTheme.warning;
    final icon = isNormal ? Icons.verified_user_rounded : isRestricted ? Icons.gpp_bad_rounded : Icons.shield_outlined;
    final label = _safetyStateLabel(state);
    final description = _safetyStateDescription(state);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color.withValues(alpha: 0.15), color.withValues(alpha: 0.04)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.15), shape: BoxShape.circle),
          child: Icon(icon, color: color, size: 36),
        ),
        const SizedBox(height: 14),
        Text(label, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: color)),
        const SizedBox(height: 8),
        Text(description, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary, height: 1.5)),
      ]),
    );
  }

  Widget _buildSafeCard() {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: AppTheme.success.withValues(alpha: 0.12), shape: BoxShape.circle),
          child: const Icon(Icons.check_circle_rounded, color: AppTheme.success, size: 22),
        ),
        const SizedBox(width: 14),
        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('All Clear', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
          SizedBox(height: 4),
          Text('No active safety concerns. You are cleared for standard recovery monitoring.',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary, height: 1.4)),
        ])),
      ]),
    );
  }

  Widget _buildDetailsCard({
    required String handoffStatus,
    required bool goalChangeAllowed,
    required String? reassessmentDueAt,
    required String routeAvailability,
  }) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Status Details', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
        const SizedBox(height: 14),
        _detailRow('Clinical Handoff', _handoffLabel(handoffStatus)),
        const Divider(height: 20),
        _detailRow('Goal Changes', goalChangeAllowed ? 'Allowed' : 'On hold', valueColor: goalChangeAllowed ? AppTheme.success : AppTheme.warning),
        if (reassessmentDueAt != null) ...[
          const Divider(height: 20),
          _detailRow('Reassessment Due', _formatDate(reassessmentDueAt)),
        ],
        const Divider(height: 20),
        _detailRow('Emergency Routes', _routeLabel(routeAvailability)),
      ]),
    );
  }

  Widget _detailRow(String label, String value, {Color? valueColor}) {
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
      Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: valueColor ?? AppTheme.textPrimary)),
    ]);
  }

  Widget _buildInterventionsCard(List<String> interventions) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.medical_services_outlined, color: AppTheme.primary, size: 18),
          SizedBox(width: 8),
          Text('Allowed Support Types', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
        ]),
        const SizedBox(height: 12),
        ...interventions.map((i) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(children: [
                const Icon(Icons.check_rounded, color: AppTheme.success, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(
                  _interventionLabel(i),
                  style: const TextStyle(fontSize: 13, color: AppTheme.textPrimary),
                )),
              ]),
            )),
      ]),
    );
  }

  Widget _buildActionsCard(List<Map<String, dynamic>> actions) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Recommended Actions', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
        const SizedBox(height: 12),
        ...actions.map((a) {
          final label = a['label']?.toString() ?? 'Take action';
          final description = a['description']?.toString();
          final href = a['href']?.toString();
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.arrow_right_alt_rounded, color: AppTheme.primary),
              title: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
              subtitle: description != null ? Text(description, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)) : null,
              onTap: href != null ? () => context.go(href) : null,
            ),
          );
        }),
      ]),
    );
  }

  Widget _buildCrisisCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF7B1FA2).withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF7B1FA2).withValues(alpha: 0.2)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.phone_in_talk_rounded, color: Color(0xFF7B1FA2), size: 18),
          SizedBox(width: 8),
          Text('In a Crisis?', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF7B1FA2))),
        ]),
        const SizedBox(height: 10),
        const Text(
          'SAMHSA National Helpline: 1-800-662-4357 (free, confidential, 24/7)',
          style: TextStyle(fontSize: 13, color: AppTheme.textPrimary, height: 1.5),
        ),
        const SizedBox(height: 6),
        const Text(
          'If you are in immediate danger, call 911.',
          style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => context.go('/patient/chat'),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: Color(0xFF7B1FA2)),
            foregroundColor: const Color(0xFF7B1FA2),
          ),
          icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
          label: const Text('Talk to Support AI'),
        ),
      ]),
    );
  }

  String _safetyStateLabel(String state) {
    switch (state) {
      case 'MONITORING_AVAILABLE': return 'Monitoring Available';
      case 'MONITORING_PAUSED': return 'Monitoring Paused';
      case 'CLINICAL_HANDOFF_ACTIVE': return 'Clinical Handoff Active';
      case 'SAFETY_REVIEW_REQUIRED': return 'Safety Review Required';
      case 'EMERGENCY_HANDOFF': return 'Emergency Handoff';
      default: return state.replaceAll('_', ' ');
    }
  }

  String _safetyStateDescription(String state) {
    switch (state) {
      case 'MONITORING_AVAILABLE':
        return 'Your recovery is being monitored. No safety concerns have been flagged.';
      case 'MONITORING_PAUSED':
        return 'Monitoring is currently paused. Your care team will review and resume when appropriate.';
      case 'CLINICAL_HANDOFF_ACTIVE':
        return 'A clinical team member is actively involved in your care right now.';
      case 'SAFETY_REVIEW_REQUIRED':
        return 'Your care team has requested a safety review. Please follow up with them.';
      case 'EMERGENCY_HANDOFF':
        return 'This situation requires immediate professional support. Please reach out now.';
      default:
        return 'Your safety status is being managed by your care team.';
    }
  }

  String _handoffLabel(String status) {
    switch (status) {
      case 'NONE': return 'Not required';
      case 'PENDING': return 'Pending review';
      case 'ACKNOWLEDGED': return 'Acknowledged';
      case 'REVIEW_IN_PROGRESS': return 'In review';
      case 'PLAN_ESTABLISHED': return 'Plan in place';
      case 'EMERGENCY_HANDOFF': return 'Emergency active';
      default: return status.replaceAll('_', ' ');
    }
  }

  String _routeLabel(String availability) {
    switch (availability) {
      case 'AVAILABLE': return 'Available';
      case 'PARTIAL': return 'Partially available';
      case 'UNAVAILABLE': return 'Unavailable';
      case 'NOT_REQUIRED': return 'Not required';
      default: return availability.replaceAll('_', ' ');
    }
  }

  String _interventionLabel(String code) {
    switch (code) {
      case 'PEER_SUPPORT': return 'Peer Support';
      case 'COUNSELING': return 'Counseling';
      case 'MEDICATION_SUPPORT': return 'Medication Support';
      case 'CRISIS_LINE': return 'Crisis Line Access';
      case 'CHATBOT_SUPPORT': return 'AI Support Chat';
      default: return code.replaceAll('_', ' ');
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
