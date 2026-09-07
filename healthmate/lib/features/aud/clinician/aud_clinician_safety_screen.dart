import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/aud_provider.dart';
import '../../../shared/widgets/app_card.dart';

class AudClinicianSafetyScreen extends StatefulWidget {
  const AudClinicianSafetyScreen({super.key});

  @override
  State<AudClinicianSafetyScreen> createState() => _AudClinicianSafetyScreenState();
}

class _AudClinicianSafetyScreenState extends State<AudClinicianSafetyScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AudProvider>().loadClinicianSafetyCases();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AudProvider>();
    return _buildBody(provider);
  }

  Widget _buildBody(AudProvider provider) {
    if (provider.isLoading && provider.clinicianSafetyCases.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.error != null && provider.clinicianSafetyCases.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.error_outline_rounded, color: AppTheme.error, size: 48),
          const SizedBox(height: 12),
          Text(provider.error!, style: const TextStyle(color: AppTheme.textSecondary)),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () => context.read<AudProvider>().loadClinicianSafetyCases(),
            child: const Text('Retry'),
          ),
        ]),
      );
    }

    if (provider.clinicianSafetyCases.isEmpty) {
      return const Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.shield_rounded, size: 64, color: AppTheme.success),
          SizedBox(height: 16),
          Text('No active safety cases', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
          SizedBox(height: 6),
          Text('All patients are within safe parameters', style: TextStyle(color: AppTheme.textSecondary)),
        ]),
      );
    }

    return RefreshIndicator(
      onRefresh: () => context.read<AudProvider>().loadClinicianSafetyCases(),
      child: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: provider.clinicianSafetyCases.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) => _buildCase(provider.clinicianSafetyCases[i]),
      ),
    );
  }

  Widget _buildCase(Map<String, dynamic> item) {
    // SafetyCaseProjectionSchema fields
    final patientId = item['patientId']?.toString() ?? '';
    final severity = item['severity']?.toString() ?? '';
    final domain = item['domain']?.toString() ?? '';
    final lifecycle = item['lifecycle']?.toString() ?? '';
    final detectedAt = item['detectedAt']?.toString() ?? '';

    final severityColor = (severity == 'S0_EMERGENCY' || severity == 'S1_URGENT')
        ? AppTheme.error
        : severity == 'S2_PRIORITY'
            ? AppTheme.warning
            : AppTheme.textSecondary;

    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 4,
            height: 48,
            decoration: BoxDecoration(color: severityColor, borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(domain.replaceAll('_', ' '), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
              const SizedBox(height: 2),
              Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(color: severityColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
                  child: Text(severity, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: severityColor)),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(color: AppTheme.textSecondary.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
                  child: Text(lifecycle, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppTheme.textSecondary)),
                ),
              ]),
            ]),
          ),
        ]),
        if (patientId.isNotEmpty) ...[
          const SizedBox(height: 10),
          const Divider(height: 1),
          const SizedBox(height: 10),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.person_rounded, size: 13, color: AppTheme.textSecondary),
            const SizedBox(width: 6),
            Expanded(child: Text('Patient: $patientId', style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary))),
          ]),
        ],
        if (detectedAt.isNotEmpty) ...[
          const SizedBox(height: 6),
          Row(children: [
            const Icon(Icons.access_time_rounded, size: 13, color: AppTheme.textSecondary),
            const SizedBox(width: 6),
            Text(_formatDate(detectedAt), style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
          ]),
        ],
      ]),
    );
  }

  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${m[dt.month - 1]} ${dt.day}, ${dt.year}';
    } catch (_) {
      return iso;
    }
  }
}
