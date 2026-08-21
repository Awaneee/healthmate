import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/patient_provider.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/loading_widget.dart';

class GraphAnalysisScreen extends StatelessWidget {
  const GraphAnalysisScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final metrics = context.watch<PatientProvider>().networkMetrics;

    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(title: const Text('Brain Network')),
      body: metrics == null
          ? const EmptyStateWidget(icon: Icons.account_tree_outlined, title: 'No network data available')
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
                    Text('Demo / Research Analysis — Graph-based EEG Analysis', style: TextStyle(fontSize: 12, color: Colors.orange)),
                  ]),
                ),
                const SizedBox(height: 16),
                AppCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(children: [
                    Row(children: [
                      _MetricCard('Network Density', metrics.networkDensity.toStringAsFixed(2), Icons.grid_on_rounded, AppTheme.primary),
                      const SizedBox(width: 12),
                      _MetricCard('Avg Degree', metrics.averageDegree.toStringAsFixed(1), Icons.hub_rounded, AppTheme.eegColor),
                      const SizedBox(width: 12),
                      _MetricCard('Clustering', metrics.clusteringCoefficient.toStringAsFixed(2), Icons.bubble_chart_rounded, AppTheme.secondary),
                    ]),
                  ]),
                ),
                const SizedBox(height: 16),
                // Simulated network graph visualization
                AppCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('EEG Channel Network', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
                    const SizedBox(height: 4),
                    const Text('Nodes = channels, edges = functional connections', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                    const SizedBox(height: 16),
                    SizedBox(height: 240, child: _NetworkGraph()),
                  ]),
                ),
                const SizedBox(height: 16),
                const Text('Important Channels', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
                const SizedBox(height: 4),
                const Text('Ranked by network centrality score', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                const SizedBox(height: 12),
                ...metrics.importantChannels.asMap().entries.map((e) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _ChannelCard(rank: e.key + 1, ch: e.value),
                )),
              ]),
            ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  const _MetricCard(this.label, this.value, this.icon, this.color);

  @override
  Widget build(BuildContext context) {
    return Expanded(child: Column(children: [
      Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
        child: Icon(icon, color: color, size: 22),
      ),
      const SizedBox(height: 8),
      Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.textPrimary)),
      Text(label, style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary), textAlign: TextAlign.center),
    ]));
  }
}

class _NetworkGraph extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // Static positions for 8 EEG nodes in a head-like arrangement
    final nodes = [
      _Node('Fp1', 0.25, 0.1), _Node('Fp2', 0.65, 0.1),
      _Node('F3', 0.15, 0.4), _Node('F4', 0.75, 0.4),
      _Node('C3', 0.1, 0.65), _Node('C4', 0.8, 0.65),
      _Node('P3', 0.25, 0.88), _Node('P4', 0.65, 0.88),
    ];
    final edges = [
      [0, 1], [0, 2], [1, 3], [2, 4], [3, 5], [2, 3],
      [4, 6], [5, 7], [6, 7], [0, 3], [1, 2], [4, 5],
    ];

    return CustomPaint(
      painter: _GraphPainter(nodes: nodes, edges: edges),
      child: Stack(
        children: nodes.asMap().entries.map((e) {
          final n = e.value;
          final isImportant = e.key < 3;
          return Positioned(
            left: n.x * 300 - 18,
            top: n.y * 220 - 14,
            child: Column(children: [
              Container(
                width: 36, height: 28,
                decoration: BoxDecoration(
                  color: isImportant ? AppTheme.eegColor : AppTheme.primary.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [BoxShadow(color: AppTheme.eegColor.withValues(alpha: 0.3), blurRadius: 6, spreadRadius: 1)],
                ),
                child: Center(child: Text(n.label, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Colors.white))),
              ),
            ]),
          );
        }).toList(),
      ),
    );
  }
}

class _Node {
  final String label;
  final double x, y;
  const _Node(this.label, this.x, this.y);
}

class _GraphPainter extends CustomPainter {
  final List<_Node> nodes;
  final List<List<int>> edges;

  _GraphPainter({required this.nodes, required this.edges});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppTheme.eegColor.withValues(alpha: 0.2)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    for (final edge in edges) {
      final a = nodes[edge[0]];
      final b = nodes[edge[1]];
      canvas.drawLine(Offset(a.x * size.width, a.y * size.height),
          Offset(b.x * size.width, b.y * size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ChannelCard extends StatelessWidget {
  final int rank;
  final dynamic ch;
  const _ChannelCard({required this.rank, required this.ch});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(children: [
        Container(
          width: 32, height: 32,
          decoration: const BoxDecoration(color: AppTheme.eegColor, shape: BoxShape.circle),
          child: Center(child: Text('#$rank', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700))),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(ch.channelName, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
          Text(ch.role, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
        ])),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${(ch.score * 100).round()}%', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.eegColor)),
          const Text('centrality', style: TextStyle(fontSize: 10, color: AppTheme.textSecondary)),
        ]),
      ]),
    );
  }
}
