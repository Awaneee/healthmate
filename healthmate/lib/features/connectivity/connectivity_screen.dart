import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/patient_provider.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/loading_widget.dart';

class ConnectivityScreen extends StatelessWidget {
  const ConnectivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PatientProvider>();
    final eeg = provider.latestEEG;
    final conn = eeg?.connectivity;

    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(title: const Text('Brain Connectivity')),
      body: conn == null
          ? const EmptyStateWidget(icon: Icons.hub_outlined, title: 'No connectivity data available')
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
                  ),
                  child: const Row(children: [
                    Icon(Icons.science_outlined, size: 14, color: Colors.orange),
                    SizedBox(width: 8),
                    Text('Demo / Research Analysis — EEG Functional Connectivity', style: TextStyle(fontSize: 12, color: Colors.orange)),
                  ]),
                ),
                const SizedBox(height: 16),
                AppCard(
                  padding: const EdgeInsets.all(16),
                  child: Row(children: [
                    _MetricChip('Avg Connectivity', '${(conn.averageConnectivity * 100).round()}%', AppTheme.eegColor),
                    _MetricChip('Channels', '${conn.channelNames.length}', AppTheme.primary),
                    _MetricChip('Status', 'Analyzed', AppTheme.success),
                  ]),
                ),
                const SizedBox(height: 16),
                const Text('Functional Connectivity Matrix', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
                const SizedBox(height: 4),
                const Text('Higher values indicate stronger functional coupling between regions', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                const SizedBox(height: 12),
                AppCard(
                  padding: const EdgeInsets.all(12),
                  child: Column(children: [
                    // Channel labels row
                    Row(children: [
                      const SizedBox(width: 36),
                      ...conn.channelNames.map((n) => Expanded(
                        child: Text(n, style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w600, color: AppTheme.textSecondary), textAlign: TextAlign.center),
                      )),
                    ]),
                    const SizedBox(height: 4),
                    ...conn.matrix.asMap().entries.map((row) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 1),
                      child: Row(children: [
                        SizedBox(width: 36, child: Text(conn.channelNames[row.key],
                            style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w600, color: AppTheme.textSecondary))),
                        ...row.value.asMap().entries.map((cell) => Expanded(
                          child: Container(
                            height: 28,
                            margin: const EdgeInsets.all(1),
                            decoration: BoxDecoration(
                              color: _cellColor(cell.value),
                              borderRadius: BorderRadius.circular(3),
                            ),
                            child: Center(
                              child: Text(cell.value.toStringAsFixed(1),
                                  style: TextStyle(fontSize: 7, fontWeight: FontWeight.w600,
                                      color: cell.value > 0.6 ? Colors.white : AppTheme.textPrimary)),
                            ),
                          ),
                        )),
                      ]),
                    )),
                  ]),
                ),
                const SizedBox(height: 16),
                AppCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Strongest Connections', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
                    const SizedBox(height: 12),
                    ...conn.strongestConnections.asMap().entries.map((e) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(children: [
                        Container(
                          width: 24, height: 24,
                          decoration: BoxDecoration(color: AppTheme.eegColor.withValues(alpha: 0.1), shape: BoxShape.circle),
                          child: Center(child: Text('${e.key + 1}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.eegColor))),
                        ),
                        const SizedBox(width: 10),
                        Text(e.value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
                        const Spacer(),
                        Container(
                          width: 60, height: 8,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: [AppTheme.eegColor.withValues(alpha: 0.3), AppTheme.eegColor]),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ]),
                    )),
                  ]),
                ),
                const SizedBox(height: 16),
                // Heatmap legend
                AppCard(
                  padding: const EdgeInsets.all(12),
                  child: Row(children: [
                    const Text('Low', style: TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
                    Expanded(child: Container(
                      height: 12,
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFFE3F2FD), Color(0xFF1565C0)]),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    )),
                    const Text('High', style: TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
                  ]),
                ),
              ]),
            ),
    );
  }

  Color _cellColor(double value) {
    final t = value.clamp(0.0, 1.0);
    return Color.lerp(const Color(0xFFE3F2FD), const Color(0xFF1565C0), t)!;
  }
}

class _MetricChip extends StatelessWidget {
  final String label, value;
  final Color color;
  const _MetricChip(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Expanded(child: Column(children: [
      Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color)),
      Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary), textAlign: TextAlign.center),
    ]));
  }
}
