import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/patient_provider.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/loading_widget.dart';
import '../../models/check_in.dart';

class RecoveryScreen extends StatelessWidget {
  const RecoveryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PatientProvider>();
    final checkIns = provider.checkIns;

    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(title: const Text('Recovery')),
      body: provider.isLoading
          ? const LoadingWidget()
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _CheckInCTA(onTap: () => context.go('/patient/recovery/checkin')),
                const SizedBox(height: 16),
                if (checkIns.isNotEmpty) ...[
                  _TrendCharts(checkIns: checkIns),
                  const SizedBox(height: 16),
                ],
                const Text('Recovery & Wellness', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
                const SizedBox(height: 12),
                ..._tips.map((t) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _TipCard(tip: t),
                )),
              ]),
            ),
    );
  }
}

class _CheckInCTA extends StatelessWidget {
  final VoidCallback onTap;
  const _CheckInCTA({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [AppTheme.secondary, Color(0xFF00695C)]),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Daily Check-in', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
          const SizedBox(height: 6),
          Text("Track today's craving, stress & mood", style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.85))),
        ])),
        ElevatedButton(
          onPressed: onTap,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: AppTheme.secondary,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          ),
          child: const Text('Start', style: TextStyle(fontWeight: FontWeight.w700)),
        ),
      ]),
    );
  }
}

class _TrendCharts extends StatelessWidget {
  final List<CheckIn> checkIns;
  const _TrendCharts({required this.checkIns});

  @override
  Widget build(BuildContext context) {
    final recent = checkIns.take(7).toList().reversed.toList();

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Recent Trends (7 days)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
        const SizedBox(height: 16),
        SizedBox(
          height: 160,
          child: LineChart(LineChartData(
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              getDrawingHorizontalLine: (_) => const FlLine(color: AppTheme.divider, strokeWidth: 0.8),
            ),
            titlesData: FlTitlesData(
              leftTitles: AxisTitles(sideTitles: SideTitles(
                showTitles: true, reservedSize: 28,
                getTitlesWidget: (v, _) => Text('${v.round()}', style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary)),
              )),
              bottomTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            ),
            borderData: FlBorderData(show: false),
            minY: 0, maxY: 10,
            lineBarsData: [
              _line(recent.map((c) => c.cravingLevel.toDouble()).toList(), AppTheme.error),
              _line(recent.map((c) => c.stressLevel.toDouble()).toList(), Colors.orange),
              _line(recent.map((c) => c.moodLevel.toDouble()).toList(), AppTheme.success),
              _line(recent.map((c) => c.sleepQuality.toDouble()).toList(), AppTheme.primary),
            ],
          )),
        ),
        const SizedBox(height: 12),
        Wrap(spacing: 16, children: [
          _Legend('Craving', AppTheme.error),
          _Legend('Stress', Colors.orange),
          _Legend('Mood', AppTheme.success),
          _Legend('Sleep', AppTheme.primary),
        ]),
      ]),
    );
  }

  LineChartBarData _line(List<double> data, Color color) => LineChartBarData(
    spots: data.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value)).toList(),
    isCurved: true,
    color: color,
    barWidth: 2,
    dotData: const FlDotData(show: false),
  );
}

class _Legend extends StatelessWidget {
  final String label;
  final Color color;
  const _Legend(this.label, this.color);

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
    const SizedBox(width: 4),
    Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
  ]);
}

const _tips = [
  _Tip(Icons.air_rounded, 'Manage Cravings', 'Simple grounding techniques: the 5-4-3-2-1 method, box breathing, or holding ice. Cravings peak and pass — usually within 20 minutes.'),
  _Tip(Icons.bedtime_rounded, 'Improve Sleep', 'Consistent sleep schedule, dark room, no screens 30 minutes before bed. Good sleep reduces next-day cravings significantly.'),
  _Tip(Icons.psychology_rounded, 'Recognise Triggers', 'Keep a trigger journal. Note situations, emotions, people or places that increase urges. Awareness is the first step.'),
  _Tip(Icons.people_rounded, 'Stay Connected', 'Reach out to someone you trust today. Isolation increases relapse risk. A short text is enough.'),
  _Tip(Icons.medical_services_rounded, 'Follow Your Treatment Plan', 'Continue prescribed medications and therapy sessions. If something isn\'t working, speak to your doctor — don\'t stop alone.'),
];

class _Tip {
  final IconData icon;
  final String title, body;
  const _Tip(this.icon, this.title, this.body);
}

class _TipCard extends StatelessWidget {
  final _Tip tip;
  const _TipCard({required this.tip});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: AppTheme.recoveryColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
          child: Icon(tip.icon, color: AppTheme.recoveryColor, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tip.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
          const SizedBox(height: 6),
          Text(tip.body, style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary, height: 1.4)),
        ])),
      ]),
    );
  }
}
