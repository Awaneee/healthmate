import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/aud_provider.dart';
import '../../../shared/widgets/app_card.dart';

class AudClinicianPatientsScreen extends StatefulWidget {
  const AudClinicianPatientsScreen({super.key});

  @override
  State<AudClinicianPatientsScreen> createState() => _AudClinicianPatientsScreenState();
}

class _AudClinicianPatientsScreenState extends State<AudClinicianPatientsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AudProvider>().loadClinicianPatients();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AudProvider>();
    return _buildBody(provider);
  }

  Widget _buildBody(AudProvider provider) {
    if (provider.isLoading && provider.clinicianPatients.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.error != null && provider.clinicianPatients.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.error_outline_rounded, color: AppTheme.error, size: 48),
          const SizedBox(height: 12),
          Text(provider.error!, style: const TextStyle(color: AppTheme.textSecondary)),
          const SizedBox(height: 20),
          ElevatedButton(onPressed: () => context.read<AudProvider>().loadClinicianPatients(), child: const Text('Retry')),
        ]),
      );
    }

    return RefreshIndicator(
      onRefresh: () => context.read<AudProvider>().loadClinicianPatients(),
      child: provider.clinicianPatients.isEmpty
          ? const Center(child: Text('No patients assigned', style: TextStyle(color: AppTheme.textSecondary)))
          : ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: provider.clinicianPatients.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final patient = provider.clinicianPatients[i];
                final name = patient['name']?.toString() ?? 'Unknown';
                final patientId = patient['patientId']?.toString() ?? '';
                final onboardingStatus = patient['onboardingStatus']?.toString() ?? '';
                final color = onboardingStatus == 'COMPLETE' ? AppTheme.success : AppTheme.warning;

                return AppCard(
                  onTap: patientId.isNotEmpty
                      ? () => context.push('/aud/clinician/patients/$patientId')
                      : null,
                  child: Row(children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: AppTheme.primary.withValues(alpha: 0.12),
                      child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?',
                          style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.primary)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
                        const SizedBox(height: 2),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
                          child: Text(onboardingStatus, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: color)),
                        ),
                      ]),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary),
                  ]),
                );
              },
            ),
    );
  }
}
