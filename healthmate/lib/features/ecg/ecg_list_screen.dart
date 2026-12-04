import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/patient_provider.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/loading_widget.dart';
import '../../models/ecg_record.dart';

class ECGListScreen extends StatelessWidget {
  const ECGListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PatientProvider>();
    final records = provider.ecgRecords;

    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(title: const Text('ECG Recordings')),
      body: records.isEmpty
          ? const EmptyStateWidget(icon: Icons.monitor_heart_outlined, title: 'No ECG recordings yet')
          : ListView.separated(
              padding: const EdgeInsets.all(20),
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemCount: records.length,
              itemBuilder: (_, i) => _ECGCard(record: records[i], onTap: () => context.go('/patient/sensors/ecg/${records[i].id}')),
            ),
    );
  }
}

class _ECGCard extends StatelessWidget {
  final ECGRecord record;
  final VoidCallback onTap;

  const _ECGCard({required this.record, required this.onTap}); // ignore: unused_element

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('MMM d, h:mm a');
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Row(children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(color: AppTheme.ecgColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
          child: const Icon(Icons.monitor_heart_rounded, color: AppTheme.ecgColor),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(fmt.format(record.recordedAt), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
          const SizedBox(height: 4),
          Text('${record.heartRate} BPM · ${record.rhythm}', style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
          Text('Quality: ${record.signalQuality}', style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
        ])),
        const Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary),
      ]),
    );
  }
}
