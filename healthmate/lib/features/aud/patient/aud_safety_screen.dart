import 'package:flutter/material.dart';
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
      appBar: AppBar(title: const Text('Safety Status'), leading: const BackButton()),
      body: _buildBody(provider),
    );
  }

  Widget _buildBody(AudProvider provider) {
    if (provider.isLoading && provider.safetyData == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.error != null && provider.safetyData == null) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.error_outline_rounded, color: AppTheme.error, size: 48),
          const SizedBox(height: 12),
          Text(provider.error!, style: const TextStyle(color: AppTheme.textSecondary)),
          const SizedBox(height: 20),
          ElevatedButton(onPressed: () => context.read<AudProvider>().loadSafety(), child: const Text('Retry')),
        ]),
      );
    }
    final data = provider.safetyData;
    if (data == null) return const SizedBox.shrink();
    final safetyState = data['safetyState']?.toString() ?? '';
    final handoffStatus = data['handoffStatus']?.toString() ?? '';
    final goalChangeAllowed = data['goalChangeAllowed'] as bool? ?? false;
    final reassessmentDueAt = data['reassessmentDueAt']?.toString();
    final routeAvailability = data['routeAvailability']?.toString() ?? '';
    final interventions = (data['allowedSubjectiveInterventions'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        [];

    return RefreshIndicator(
      onRefresh: () => context.read<AudProvider>().loadSafety(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _safetyStateCard(safetyState),
          const SizedBox(height: 16),
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _infoRow('Handoff Status', handoffStatus),
              const Divider(height: 24),
              _infoRow('Goal Change Allowed', goalChangeAllowed ? 'Yes' : 'No'),
              const Divider(height: 24),
              _infoRow('Reassessment Due', reassessmentDueAt ?? 'None scheduled'),
              const Divider(height: 24),
              _infoRow('Route Availability', routeAvailability),
            ]),
          ),
          const SizedBox(height: 20),
          const Text('Active Interventions', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
          const SizedBox(height: 10),
          if (interventions.isEmpty)
            const AppCard(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Text('No active interventions', style: TextStyle(color: AppTheme.textSecondary)),
                ),
              ),
            )
          else
            ...interventions.map((i) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AppCard(
                    child: Row(children: [
                      const Icon(Icons.check_circle_outline_rounded, color: AppTheme.success, size: 20),
                      const SizedBox(width: 10),
                      Expanded(child: Text(i.replaceAll('_', ' '), style: const TextStyle(fontSize: 13, color: AppTheme.textPrimary))),
                    ]),
                  ),
                )),
        ]),
      ),
    );
  }

  Widget _safetyStateCard(String state) {
    final color = state == 'MONITORING_AVAILABLE'
        ? AppTheme.success
        : state.contains('RESTRICTED') || state.contains('RISK')
            ? AppTheme.error
            : AppTheme.warning;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(children: [
        Icon(
          state == 'MONITORING_AVAILABLE' ? Icons.shield_rounded : Icons.warning_amber_rounded,
          color: color,
          size: 40,
        ),
        const SizedBox(height: 10),
        Text(
          state.replaceAll('_', ' '),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: color),
        ),
      ]),
    );
  }

  Widget _infoRow(String label, String value) {
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
      Flexible(child: Text(value, textAlign: TextAlign.end, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppTheme.textPrimary))),
    ]);
  }
}
