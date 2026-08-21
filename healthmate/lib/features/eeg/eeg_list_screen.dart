import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/patient_provider.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/loading_widget.dart';

class EEGListScreen extends StatelessWidget {
  const EEGListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PatientProvider>();

    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        title: const Text('Health Monitoring'),
        actions: [
          IconButton(icon: const Icon(Icons.notifications_outlined), onPressed: () {}),
        ],
      ),
      body: provider.isLoading
          ? const LoadingWidget()
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _CategoryCard(
                  title: 'EEG',
                  subtitle: 'Brainwave recordings & AI analysis',
                  icon: Icons.psychology_rounded,
                  color: AppTheme.eegColor,
                  badge: '${provider.eegRecords.length} recordings',
                  onTap: () => context.go('/patient/health/eeg/${provider.eegRecords.isNotEmpty ? provider.eegRecords.first.id : "eeg001"}'),
                ),
                const SizedBox(height: 12),
                _CategoryCard(
                  title: 'ECG',
                  subtitle: 'Heart rhythm & rate monitoring',
                  icon: Icons.monitor_heart_rounded,
                  color: AppTheme.ecgColor,
                  badge: '${provider.ecgRecords.length} recordings',
                  onTap: () => context.go('/patient/health/ecg'),
                ),
                const SizedBox(height: 12),
                _CategoryCard(
                  title: 'Live Sensors',
                  subtitle: 'Heart rate, SpO2, temperature & more',
                  icon: Icons.sensors_rounded,
                  color: AppTheme.sensorColor,
                  badge: 'Connected',
                  onTap: () => context.go('/patient/health/sensors'),
                ),
                const SizedBox(height: 12),
                _CategoryCard(
                  title: 'Brain Connectivity',
                  subtitle: 'Functional connectivity heatmap',
                  icon: Icons.hub_rounded,
                  color: AppTheme.eegColor,
                  badge: 'EEG-based',
                  onTap: () => context.go('/patient/health/connectivity'),
                ),
                const SizedBox(height: 12),
                _CategoryCard(
                  title: 'Brain Network',
                  subtitle: 'Graph-based network analysis',
                  icon: Icons.account_tree_rounded,
                  color: const Color(0xFF7C4DFF),
                  badge: 'AI Analysis',
                  onTap: () => context.go('/patient/health/graph'),
                ),
                const SizedBox(height: 12),
                _CategoryCard(
                  title: 'Objective Monitoring',
                  subtitle: 'ESP32 live ECG, PPG, GSR, IMU & Temperature',
                  icon: Icons.biotech_rounded,
                  color: const Color(0xFF1E88E5),
                  badge: 'Live',
                  onTap: () => context.go('/patient/health/objective'),
                ),
              ],
            ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final String title, subtitle, badge;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _CategoryCard({
    required this.title, required this.subtitle, required this.icon,
    required this.color, required this.badge, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(18),
      child: Row(children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: color, size: 28),
        ),
        const SizedBox(width: 16),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
        ])),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
            child: Text(badge, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: 8),
          const Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary),
        ]),
      ]),
    );
  }
}
