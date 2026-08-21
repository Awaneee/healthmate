import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/ecg_record.dart';
import '../../providers/patient_provider.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/loading_widget.dart';

class ECGDetailScreen extends StatelessWidget {
  final String recordId;
  const ECGDetailScreen({super.key, required this.recordId});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PatientProvider>();
    ECGRecord? record;
    try {
      record = provider.ecgRecords.firstWhere((r) => r.id == recordId);
    } catch (_) {
      record = provider.ecgRecords.isNotEmpty ? provider.ecgRecords.first : null;
    }

    if (record == null) return const Scaffold(body: LoadingWidget());

    final fmt = DateFormat('MMM d, yyyy · h:mm a');
    final spots = record.waveformSamples.asMap().entries
        .map((e) => FlSpot(e.key.toDouble(), e.value))
        .toList();

    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(title: const Text('ECG Analysis')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          AppCard(
            child: Row(children: [
              _InfoItem(Icons.favorite_rounded, '${record.heartRate}', 'BPM', AppTheme.ecgColor),
              _InfoItem(Icons.schedule_rounded, '${record.durationSeconds}s', 'Duration', AppTheme.primary),
              _InfoItem(Icons.signal_cellular_alt_rounded, record.signalQuality, 'Quality', AppTheme.success),
            ]),
          ),
          const SizedBox(height: 16),
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('ECG Waveform', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
                Text(fmt.format(record.recordedAt), style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
              ]),
              const SizedBox(height: 4),
              const Text('Demo waveform — research only', style: TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
              const SizedBox(height: 14),
              SizedBox(
                height: 160,
                child: LineChart(LineChartData(
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) => const FlLine(color: AppTheme.divider, strokeWidth: 0.5),
                  ),
                  titlesData: const FlTitlesData(show: false),
                  borderData: FlBorderData(show: false),
                  lineBarsData: [LineChartBarData(
                    spots: spots,
                    isCurved: false,
                    color: AppTheme.ecgColor,
                    barWidth: 1.5,
                    dotData: const FlDotData(show: false),
                  )],
                  minY: -1.2,
                  maxY: 1.2,
                )),
              ),
            ]),
          ),
          const SizedBox(height: 16),
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Rhythm Analysis', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              _DetailRow('Rhythm', record.rhythm),
              _DetailRow('Heart Rate', '${record.heartRate} BPM'),
              _DetailRow('Recording Date', fmt.format(record.recordedAt)),
              _DetailRow('Signal Quality', record.signalQuality),
              const SizedBox(height: 12),
              Text(record.interpretation, style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary, height: 1.5)),
            ]),
          ),
          const SizedBox(height: 16),
          const Text('Historical Recordings', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
          const SizedBox(height: 8),
          ...context.watch<PatientProvider>().ecgRecords.map((r) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppCard(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                const Icon(Icons.monitor_heart_rounded, color: AppTheme.ecgColor, size: 20),
                const SizedBox(width: 10),
                Expanded(child: Text(fmt.format(r.recordedAt), style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary))),
                Text('${r.heartRate} BPM', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
              ]),
            ),
          )),
        ]),
      ),
    );
  }
}

class _InfoItem extends StatelessWidget {
  final IconData icon;
  final String value, label;
  final Color color;
  const _InfoItem(this.icon, this.value, this.label, this.color);

  @override
  Widget build(BuildContext context) {
    return Expanded(child: Column(children: [
      Icon(icon, color: color, size: 22),
      const SizedBox(height: 4),
      Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
      Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
    ]));
  }
}

class _DetailRow extends StatelessWidget {
  final String label, value;
  const _DetailRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label, style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
        Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
      ]),
    );
  }
}
