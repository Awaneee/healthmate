import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/aud_provider.dart';
import '../../../shared/widgets/app_card.dart';

class AudProgressScreen extends StatefulWidget {
  const AudProgressScreen({super.key});

  @override
  State<AudProgressScreen> createState() => _AudProgressScreenState();
}

class _AudProgressScreenState extends State<AudProgressScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AudProvider>().loadProgress();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AudProvider>();
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(title: const Text('Progress')),
      body: _buildBody(provider),
    );
  }

  Widget _buildBody(AudProvider provider) {
    if (provider.isLoading && provider.progressData == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.error != null && provider.progressData == null) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.error_outline_rounded, color: AppTheme.error, size: 48),
          const SizedBox(height: 12),
          Text(provider.error!, style: const TextStyle(color: AppTheme.textSecondary)),
          const SizedBox(height: 20),
          ElevatedButton(onPressed: () => context.read<AudProvider>().loadProgress(), child: const Text('Retry')),
        ]),
      );
    }
    final data = provider.progressData;
    if (data == null) return const SizedBox.shrink();
    final points = (data['points'] as List<dynamic>?)
            ?.map((e) => e as Map<String, dynamic>)
            .toList() ??
        [];

    return RefreshIndicator(
      onRefresh: () => context.read<AudProvider>().loadProgress(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (points.isNotEmpty) ...[
            const Text('Weekly Trends', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
            const SizedBox(height: 12),
            AppCard(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                SizedBox(height: 200, child: _buildChart(points)),
                const SizedBox(height: 16),
                _buildLegend(),
              ]),
            ),
            const SizedBox(height: 20),
          ],
          const Text('Weekly Breakdown', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
          const SizedBox(height: 10),
          ...points.asMap().entries.map((e) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _buildWeekCard(e.key + 1, e.value),
              )),
        ]),
      ),
    );
  }

  Widget _buildChart(List<Map<String, dynamic>> points) {
    List<FlSpot> cravingSpots = [];
    List<FlSpot> confidenceSpots = [];
    List<FlSpot> moodSpots = [];

    for (int i = 0; i < points.length; i++) {
      final answers = points[i]['answers'] as Map<String, dynamic>?;
      if (answers == null) continue;
      final craving = (answers['craving'] as num?)?.toDouble();
      final confidence = (answers['recoveryConfidence'] as num?)?.toDouble();
      final mood = (answers['moodDifficulty'] as num?)?.toDouble();
      if (craving != null) cravingSpots.add(FlSpot(i.toDouble(), craving));
      if (confidence != null) confidenceSpots.add(FlSpot(i.toDouble(), confidence));
      if (mood != null) moodSpots.add(FlSpot(i.toDouble(), mood));
    }

    return LineChart(LineChartData(
      minY: 0,
      maxY: 7,
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: 1,
        getDrawingHorizontalLine: (_) => const FlLine(color: AppTheme.divider, strokeWidth: 1),
      ),
      borderData: FlBorderData(show: false),
      titlesData: FlTitlesData(
        leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 24, getTitlesWidget: (v, _) => Text('${v.toInt()}', style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary)))),
        bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, getTitlesWidget: (v, _) => Text('W${v.toInt() + 1}', style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary)))),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      ),
      lineBarsData: [
        if (cravingSpots.isNotEmpty)
          LineChartBarData(spots: cravingSpots, color: AppTheme.error, barWidth: 2, dotData: const FlDotData(show: true), isCurved: true),
        if (confidenceSpots.isNotEmpty)
          LineChartBarData(spots: confidenceSpots, color: AppTheme.success, barWidth: 2, dotData: const FlDotData(show: true), isCurved: true),
        if (moodSpots.isNotEmpty)
          LineChartBarData(spots: moodSpots, color: AppTheme.warning, barWidth: 2, dotData: const FlDotData(show: true), isCurved: true),
      ],
    ));
  }

  Widget _buildLegend() {
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      _legendItem(AppTheme.error, 'Craving'),
      const SizedBox(width: 16),
      _legendItem(AppTheme.success, 'Confidence'),
      const SizedBox(width: 16),
      _legendItem(AppTheme.warning, 'Mood Difficulty'),
    ]);
  }

  Widget _legendItem(Color color, String label) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 4),
      Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
    ]);
  }

  Widget _buildWeekCard(int weekNum, Map<String, dynamic> point) {
    final status = point['status']?.toString() ?? '';
    final startAt = point['periodStartAt']?.toString() ?? '';
    final endAt = point['periodEndAt']?.toString() ?? '';
    final consumption = point['consumption'] as Map<String, dynamic>?;
    final answers = point['answers'] as Map<String, dynamic>?;

    Color chipColor;
    switch (status) {
      case 'COMPLETE':
        chipColor = AppTheme.success;
      case 'MISSING':
        chipColor = AppTheme.error;
      default:
        chipColor = AppTheme.textSecondary;
    }

    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Week $weekNum', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppTheme.textPrimary)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(color: chipColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
            child: Text(status, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: chipColor)),
          ),
        ]),
        const SizedBox(height: 4),
        Text(_formatDateRange(startAt, endAt), style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
        if (answers != null && status == 'COMPLETE') ...[
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            if (answers['craving'] != null) _answerBadge('Craving', answers['craving'].toString()),
            if (answers['recoveryConfidence'] != null) _answerBadge('Confidence', answers['recoveryConfidence'].toString()),
            if (answers['moodDifficulty'] != null) _answerBadge('Mood', answers['moodDifficulty'].toString()),
          ]),
        ],
        if (consumption != null) ...[
          const SizedBox(height: 8),
          Row(children: [
            Icon(
              (consumption['targetMet'] as bool? ?? false) ? Icons.check_circle_rounded : Icons.cancel_rounded,
              size: 14,
              color: (consumption['targetMet'] as bool? ?? false) ? AppTheme.success : AppTheme.error,
            ),
            const SizedBox(width: 4),
            Text(
              '${consumption['standardDrinksReported']} drinks (target: ${consumption['weeklyTarget']})',
              style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
          ]),
        ],
      ]),
    );
  }

  Widget _answerBadge(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: AppTheme.primary.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(8)),
      child: Text('$label: $value', style: const TextStyle(fontSize: 11, color: AppTheme.primary)),
    );
  }

  String _formatDateRange(String start, String end) {
    try {
      final s = DateTime.parse(start);
      final e = DateTime.parse(end);
      const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${m[s.month - 1]} ${s.day} – ${m[e.month - 1]} ${e.day}, ${e.year}';
    } catch (_) {
      return '$start – $end';
    }
  }
}
