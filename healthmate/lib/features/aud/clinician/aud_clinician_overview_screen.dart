import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/aud_provider.dart';
import '../../../shared/widgets/app_card.dart';

class AudClinicianOverviewScreen extends StatefulWidget {
  const AudClinicianOverviewScreen({super.key});

  @override
  State<AudClinicianOverviewScreen> createState() => _AudClinicianOverviewScreenState();
}

class _AudClinicianOverviewScreenState extends State<AudClinicianOverviewScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AudProvider>().loadClinicianOverview();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AudProvider>();
    return _buildBody(provider);
  }

  Widget _buildBody(AudProvider provider) {
    if (provider.isLoading && provider.clinicianOverview == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.error != null && provider.clinicianOverview == null) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.error_outline_rounded, color: AppTheme.error, size: 48),
          const SizedBox(height: 12),
          Text(provider.error!, style: const TextStyle(color: AppTheme.textSecondary)),
          const SizedBox(height: 20),
          ElevatedButton(onPressed: () => context.read<AudProvider>().loadClinicianOverview(), child: const Text('Retry')),
        ]),
      );
    }
    final data = provider.clinicianOverview;
    if (data == null) return const SizedBox.shrink();

    final assignedPatients = data['assignedPatients'] as int? ?? 0;
    final openReviewWork = data['openClinicalReviewWork'] as int? ?? 0;
    final engagementAttention = data['engagementAttention'] as int? ?? 0;
    final activeSafetyWork = data['activeSafetyWork'] as int? ?? 0;
    final monitoring = data['monitoring'] as Map<String, dynamic>? ?? {};
    final engagement = (data['engagement'] as List<dynamic>?)?.map((e) => e as Map<String, dynamic>).toList() ?? [];
    final safety = (data['safety'] as List<dynamic>?)?.map((e) => e as Map<String, dynamic>).toList() ?? [];

    return RefreshIndicator(
      onRefresh: () => context.read<AudProvider>().loadClinicianOverview(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: _statCard('Patients', assignedPatients, Icons.group_rounded, AppTheme.primary)),
            const SizedBox(width: 10),
            Expanded(child: _statCard('Reviews', openReviewWork, Icons.rate_review_rounded, AppTheme.warning)),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _statCard('Engagement', engagementAttention, Icons.notifications_rounded, AppTheme.error)),
            const SizedBox(width: 10),
            Expanded(child: _statCard('Safety', activeSafetyWork, Icons.shield_rounded, AppTheme.secondary)),
          ]),
          const SizedBox(height: 20),
          const Text('Monitoring', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
          const SizedBox(height: 10),
          AppCard(
            child: Row(children: [
              Expanded(child: _monitoringItem('Current', monitoring['current'] as int? ?? 0, AppTheme.success)),
              Expanded(child: _monitoringItem('Stale', monitoring['stale'] as int? ?? 0, AppTheme.warning)),
              Expanded(child: _monitoringItem('Unavailable', monitoring['unavailable'] as int? ?? 0, AppTheme.textSecondary)),
            ]),
          ),
          const SizedBox(height: 20),
          const Text('Engagement Alerts', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
          const SizedBox(height: 10),
          if (engagement.isEmpty)
            _emptyState('No engagement alerts')
          else
            ...engagement.map((item) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AppCard(
                    child: Row(children: [
                      const Icon(Icons.person_rounded, color: AppTheme.primary, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(item['patientName']?.toString() ?? '', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
                          Text(item['state']?.toString() ?? '', style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
                        ]),
                      ),
                      if (item['daysOverdue'] != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: AppTheme.error.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                          child: Text('${item['daysOverdue']}d overdue', style: const TextStyle(fontSize: 11, color: AppTheme.error, fontWeight: FontWeight.w600)),
                        ),
                    ]),
                  ),
                )),
          const SizedBox(height: 20),
          const Text('Safety', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
          const SizedBox(height: 10),
          if (safety.isEmpty)
            _emptyState('No active safety cases')
          else
            ...safety.map((item) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AppCard(
                    child: Row(children: [
                      const Icon(Icons.shield_rounded, color: AppTheme.error, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(item['patientName']?.toString() ?? '', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
                          Text(item['domain']?.toString() ?? '', style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
                        ]),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: AppTheme.error.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                        child: Text(item['severity']?.toString() ?? '', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.error)),
                      ),
                    ]),
                  ),
                )),
        ]),
      ),
    );
  }

  Widget _statCard(String label, int value, IconData icon, Color color) {
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 8),
        Text('$value', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: color)),
        Text(label, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
      ]),
    );
  }

  Widget _monitoringItem(String label, int count, Color color) {
    return Column(children: [
      Text('$count', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: color)),
      Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
    ]);
  }

  Widget _emptyState(String text) {
    return AppCard(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Text(text, style: const TextStyle(color: AppTheme.textSecondary)),
        ),
      ),
    );
  }
}
