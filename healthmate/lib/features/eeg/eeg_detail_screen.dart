import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../models/eeg_record.dart';
import '../../providers/patient_provider.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/loading_widget.dart';

class EEGDetailScreen extends StatefulWidget {
  final String recordId;
  const EEGDetailScreen({super.key, required this.recordId});

  @override
  State<EEGDetailScreen> createState() => _EEGDetailScreenState();
}

class _EEGDetailScreenState extends State<EEGDetailScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PatientProvider>();
    final record = provider.eegRecords.isNotEmpty ? provider.eegRecords.first : null;

    if (record == null) return const Scaffold(body: LoadingWidget());

    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        title: const Text('EEG Analysis'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [Tab(text: 'Waveform'), Tab(text: 'Frequency'), Tab(text: 'AI Analysis')],
          labelColor: AppTheme.primary,
          unselectedLabelColor: AppTheme.textSecondary,
          indicatorColor: AppTheme.primary,
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _WaveformTab(record: record),
          _FrequencyTab(record: record),
          _AIAnalysisTab(record: record),
        ],
      ),
    );
  }
}

class _WaveformTab extends StatelessWidget {
  final EEGRecord record;
  const _WaveformTab({required this.record});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AppCard(
          child: Row(children: [
            _InfoChip(Icons.schedule_rounded, '${record.durationSeconds}s', 'Duration'),
            _InfoChip(Icons.tune_rounded, '${record.channelCount} ch', 'Channels'),
            _InfoChip(Icons.signal_cellular_alt_rounded, record.signalQuality, 'Quality'),
          ]),
        ),
        const SizedBox(height: 16),
        const Text('EEG Channels', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
        const SizedBox(height: 2),
        const Text('Demo waveform — not clinical data', style: TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
        const SizedBox(height: 12),
        ...record.channels.take(6).map((ch) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _ChannelChart(channel: ch),
        )),
      ]),
    );
  }
}

class _ChannelChart extends StatelessWidget {
  final EEGChannel channel;
  const _ChannelChart({required this.channel});

  @override
  Widget build(BuildContext context) {
    final samples = channel.samples.take(128).toList();
    final spots = samples.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value)).toList();

    return AppCard(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(channel.name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.eegColor)),
        const SizedBox(height: 6),
        SizedBox(
          height: 60,
          child: LineChart(
            LineChartData(
              gridData: const FlGridData(show: false),
              titlesData: const FlTitlesData(show: false),
              borderData: FlBorderData(show: false),
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  color: AppTheme.eegColor,
                  barWidth: 1.2,
                  dotData: const FlDotData(show: false),
                  belowBarData: BarAreaData(
                    show: true,
                    color: AppTheme.eegColor.withValues(alpha: 0.05),
                  ),
                ),
              ],
              minY: -2,
              maxY: 2,
            ),
          ),
        ),
      ]),
    );
  }
}

class _FrequencyTab extends StatelessWidget {
  final EEGRecord record;
  const _FrequencyTab({required this.record});

  @override
  Widget build(BuildContext context) {
    final bands = record.frequencyBands!;
    final data = [
      _FreqBand('Delta\n0.5-4 Hz', bands.delta, const Color(0xFF5C6BC0)),
      _FreqBand('Theta\n4-8 Hz', bands.theta, const Color(0xFF7C4DFF)),
      _FreqBand('Alpha\n8-13 Hz', bands.alpha, AppTheme.primary),
      _FreqBand('Beta\n13-30 Hz', bands.beta, const Color(0xFF00897B)),
      _FreqBand('Gamma\n>30 Hz', bands.gamma, const Color(0xFFE91E63)),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.orange.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
          ),
          child: Row(children: [
            const Icon(Icons.science_outlined, size: 16, color: Colors.orange),
            const SizedBox(width: 8),
            const Text('Demo / Research Analysis — not clinical', style: TextStyle(fontSize: 12, color: Colors.orange, fontWeight: FontWeight.w600)),
          ]),
        ),
        const SizedBox(height: 16),
        AppCard(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            height: 220,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                barGroups: data.asMap().entries.map((e) => BarChartGroupData(
                  x: e.key,
                  barRods: [BarChartRodData(
                    toY: e.value.value,
                    color: e.value.color,
                    width: 32,
                    borderRadius: BorderRadius.circular(8),
                  )],
                )).toList(),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 32,
                    getTitlesWidget: (v, _) => Text('${v.round()}%', style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary)),
                  )),
                  bottomTitles: AxisTitles(sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (v, _) => Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(data[v.round()].label.split('\n').first,
                          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
                    ),
                  )),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => const FlLine(color: AppTheme.divider, strokeWidth: 1),
                ),
                borderData: FlBorderData(show: false),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        ...data.map((d) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _FreqBandRow(band: d),
        )),
      ]),
    );
  }
}

class _FreqBand {
  final String label;
  final double value;
  final Color color;
  const _FreqBand(this.label, this.value, this.color);
}

class _FreqBandRow extends StatelessWidget {
  final _FreqBand band;
  const _FreqBandRow({required this.band});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Container(width: 12, height: 12, decoration: BoxDecoration(color: band.color, shape: BoxShape.circle)),
      const SizedBox(width: 10),
      Expanded(child: Text(band.label.replaceAll('\n', ' '), style: const TextStyle(fontSize: 13, color: AppTheme.textPrimary))),
      Text('${band.value.toStringAsFixed(1)}%', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: band.color)),
    ]);
  }
}

class _AIAnalysisTab extends StatelessWidget {
  final EEGRecord record;
  const _AIAnalysisTab({required this.record});

  @override
  Widget build(BuildContext context) {
    final ai = record.aiAnalysis!;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.orange.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: const [
              Icon(Icons.warning_amber_rounded, size: 16, color: Colors.orange),
              SizedBox(width: 6),
              Text('Research Use Only', style: TextStyle(fontWeight: FontWeight.w700, color: Colors.orange)),
            ]),
            const SizedBox(height: 4),
            Text(aiDisclaimer, style: const TextStyle(fontSize: 12, color: Colors.orange)),
          ]),
        ),
        const SizedBox(height: 16),
        _ModelCard(
          modelName: 'CNN-LSTM Model',
          classification: ai.cnnLstmClassification,
          confidence: ai.cnnLstmConfidence,
          color: AppTheme.eegColor,
          icon: Icons.memory_rounded,
        ),
        const SizedBox(height: 12),
        _ModelCard(
          modelName: 'Transformer Model',
          classification: ai.transformerClassification,
          confidence: ai.transformerConfidence,
          color: const Color(0xFF7C4DFF),
          icon: Icons.auto_awesome_rounded,
        ),
        const SizedBox(height: 16),
        AppCard(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Interpretation', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
            const SizedBox(height: 10),
            Text(ai.interpretation, style: const TextStyle(fontSize: 14, color: AppTheme.textSecondary, height: 1.5)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: AppTheme.primary.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(8)),
              child: const Text(
                'This analysis requires interpretation by a qualified neurologist or clinician. Do not use for clinical decision-making.',
                style: TextStyle(fontSize: 12, color: AppTheme.primary, fontStyle: FontStyle.italic),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _ModelCard extends StatelessWidget {
  final String modelName, classification;
  final double confidence;
  final Color color;
  final IconData icon;

  const _ModelCard({required this.modelName, required this.classification, required this.confidence, required this.color, required this.icon});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Text(modelName, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
        ]),
        const SizedBox(height: 12),
        const Text('Classification', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
        const SizedBox(height: 4),
        Text(classification, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: color)),
        const SizedBox(height: 12),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('Confidence', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
          Text('${(confidence * 100).round()}%', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: color)),
        ]),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: confidence,
            backgroundColor: color.withValues(alpha: 0.1),
            color: color,
            minHeight: 6,
          ),
        ),
      ]),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String value, label;
  const _InfoChip(this.icon, this.value, this.label);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(children: [
        Icon(icon, size: 20, color: AppTheme.eegColor),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
        Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
      ]),
    );
  }
}
