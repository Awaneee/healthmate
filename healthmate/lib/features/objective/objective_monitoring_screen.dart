import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/objective_provider.dart';
import '../../models/objective_session.dart';
import '../../shared/widgets/app_card.dart';
import 'analysis_widgets.dart';

class ObjectiveMonitoringScreen extends StatefulWidget {
  const ObjectiveMonitoringScreen({super.key});

  @override
  State<ObjectiveMonitoringScreen> createState() =>
      _ObjectiveMonitoringScreenState();
}

class _ObjectiveMonitoringScreenState extends State<ObjectiveMonitoringScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  // Held so dispose() doesn't look up an ancestor while unmounting.
  late final ObjectiveProvider _objective;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _objective = context.read<ObjectiveProvider>();
    // Refresh recorded sessions whenever the History tab is opened.
    _tabs.addListener(() {
      if (!_tabs.indexIsChanging && _tabs.index == 2) _objective.loadSessionHistory();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _objective.startMonitoring();
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    _objective.stopMonitoring();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        title: const Text('Wearable Device'),
        // Back button appears only when pushed (fixture-mode Monitor), not as a tab.
        automaticallyImplyLeading: true,
        bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(text: 'Live'),
            Tab(text: 'Status'),
            Tab(text: 'History'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: const [
          _LiveTab(),
          _StatusTab(),
          _HistoryTab(),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────────────
// Live tab
// ──────────────────────────────────────────────────────────────────────

class _LiveTab extends StatelessWidget {
  const _LiveTab();

  @override
  Widget build(BuildContext context) {
    return Consumer<ObjectiveProvider>(
      builder: (context, prov, _) {
        final session = prov.activeSession;
        final isLive = session != null && session.isActive;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Session control card
              _SessionControlCard(prov: prov),
              const SizedBox(height: 16),

              if (prov.error != null)
                _ErrorBanner(prov.error!),

              if (isLive) ...[
                const SizedBox(height: 8),
                WindowAnalysisCard(
                  window: prov.latestAnalysis,
                  rangeLabel: prov.latestAnalysis == null ? 'first result after 10 s' : 'latest 10 s',
                ),
                const SizedBox(height: 12),
                SignalChart(
                  title: 'ECG (raw ADC)',
                  color: const Color(0xFFE53935),
                  points: prov.ecgPoints,
                  unit: 'counts',
                ),
                const SizedBox(height: 12),
                SignalChart(
                  title: 'PPG — Red',
                  color: const Color(0xFFFF7043),
                  points: prov.ppgRedPoints,
                  unit: 'counts',
                ),
                const SizedBox(height: 12),
                SignalChart(
                  title: 'PPG — IR',
                  color: const Color(0xFF8E24AA),
                  points: prov.ppgIrPoints,
                  unit: 'counts',
                ),
                const SizedBox(height: 12),
                SignalChart(
                  title: 'GSR (raw)',
                  color: const Color(0xFF00897B),
                  points: prov.gsrPoints,
                  unit: 'counts',
                ),
                const SizedBox(height: 12),
                SignalChart(
                  title: 'IMU Magnitude',
                  color: const Color(0xFF1E88E5),
                  points: prov.imuPoints,
                  unit: 'g',
                ),
                const SizedBox(height: 12),
                SignalChart(
                  title: 'Temperature',
                  color: const Color(0xFFFFA000),
                  points: prov.tempPoints,
                  unit: '°C',
                ),
              ] else if (!isLive && session == null) ...[
                const SizedBox(height: 32),
                const Center(
                  child: Column(children: [
                    Icon(Icons.sensors_off, size: 64, color: AppTheme.textSecondary),
                    SizedBox(height: 12),
                    Text('No active session', style: TextStyle(color: AppTheme.textSecondary)),
                    SizedBox(height: 4),
                    Text('Start monitoring to see live signals',
                        style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                  ]),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _SessionControlCard extends StatelessWidget {
  final ObjectiveProvider prov;
  const _SessionControlCard({required this.prov});

  @override
  Widget build(BuildContext context) {
    final session = prov.activeSession;
    final status = prov.status;
    final isConnected = status?.deviceConnected ?? false;

    Color statusColor;
    String statusText;
    if (session == null) {
      statusColor = AppTheme.textSecondary;
      statusText = 'No session';
    } else {
      switch (session.status) {
        case 'LIVE':
          statusColor = AppTheme.success;
          statusText = 'LIVE';
        case 'WAITING':
          statusColor = Colors.orange;
          statusText = 'Waiting for device…';
        case 'DISCONNECTED':
          statusColor = Colors.orange;
          statusText = 'Device disconnected';
        default:
          statusColor = AppTheme.textSecondary;
          statusText = session.status;
      }
    }

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: isConnected ? AppTheme.success : Colors.red,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              isConnected ? 'ESP32 connected' : 'ESP32 not connected',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isConnected ? AppTheme.success : Colors.red,
              ),
            ),
            const Spacer(),
            if (prov.loadingStatus)
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Text(
              statusText,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: statusColor),
            ),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: prov.loadingSession || (session != null && session.isActive)
                    ? null
                    : () => context.read<ObjectiveProvider>().startSession(),
                icon: const Icon(Icons.play_arrow),
                label: const Text('Start'),
                style: FilledButton.styleFrom(backgroundColor: AppTheme.success),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                onPressed: prov.loadingSession || session == null || !session.isActive
                    ? null
                    : () => context.read<ObjectiveProvider>().stopSession(),
                icon: const Icon(Icons.stop),
                label: const Text('Stop'),
                style: FilledButton.styleFrom(backgroundColor: Colors.red),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

class SignalChart extends StatelessWidget {
  final String title;
  final Color color;
  final List<SignalPoint> points;
  final String unit;
  final String emptyLabel;

  /// Optional minimum y-axis span (same unit as the data) so small-range
  /// signals such as IMU magnitude or temperature are readable. When null the
  /// original padding is used.
  final double? minSpan;

  const SignalChart({
    super.key,
    required this.title,
    required this.color,
    required this.points,
    required this.unit,
    this.emptyLabel = 'Waiting for data…',
    this.minSpan,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(width: 8, height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: 6),
            Text(title,
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary)),
            const Spacer(),
            if (points.isNotEmpty)
              Text(
                '${points.last.value.toStringAsFixed(1)} $unit',
                style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600),
              ),
          ]),
          const SizedBox(height: 8),
          SizedBox(
            height: 80,
            child: points.length < 2
                ? Center(
                    child: Text(emptyLabel,
                        style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)))
                : _buildChart(),
          ),
        ],
      ),
    );
  }

  Widget _buildChart() {
    // Build line bar data respecting break-before flags.
    // Each discontinuity starts a new LineBarsData segment.
    final segments = <List<SignalPoint>>[];
    List<SignalPoint> current = [];
    for (final p in points) {
      if (p.breakBefore && current.isNotEmpty) {
        segments.add(current);
        current = [];
      }
      current.add(p);
    }
    if (current.isNotEmpty) segments.add(current);

    final minT = points.first.tMs;
    final maxT = points.last.tMs;
    final vals = points.map((p) => p.value).toList();
    var minY = vals.reduce((a, b) => a < b ? a : b);
    var maxY = vals.reduce((a, b) => a > b ? a : b);
    var padY = (maxY - minY) * 0.1 + 1;
    final span = minSpan;
    if (span != null) {
      if (maxY - minY < span) {
        final mid = (maxY + minY) / 2;
        minY = mid - span / 2;
        maxY = mid + span / 2;
      }
      padY = (maxY - minY) * 0.1;
    }

    final barData = segments.map((seg) {
      final spots = seg
          .map((p) => FlSpot(p.tMs - minT, p.value))
          .toList();
      return LineChartBarData(
        spots: spots,
        isCurved: false,
        color: color,
        barWidth: 1.5,
        dotData: const FlDotData(show: false),
      );
    }).toList();

    return LineChart(LineChartData(
      minX: 0,
      maxX: maxT - minT,
      minY: minY - padY,
      maxY: maxY + padY,
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        getDrawingHorizontalLine: (_) =>
            const FlLine(color: Color(0x1A000000), strokeWidth: 0.5),
      ),
      titlesData: const FlTitlesData(show: false),
      borderData: FlBorderData(show: false),
      lineBarsData: barData,
      lineTouchData: const LineTouchData(enabled: false),
    ),
    // Streaming data: no tween between frames (it smears fast waveforms).
    duration: Duration.zero);
  }
}

// ──────────────────────────────────────────────────────────────────────
// Status tab
// ──────────────────────────────────────────────────────────────────────

class _StatusTab extends StatelessWidget {
  const _StatusTab();

  @override
  Widget build(BuildContext context) {
    return Consumer<ObjectiveProvider>(
      builder: (context, prov, _) {
        final st = prov.status;
        return RefreshIndicator(
          onRefresh: () => prov.refreshStatus(),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (st == null)
                Center(
                  child: prov.loadingStatus
                      ? const CircularProgressIndicator()
                      : Column(children: [
                          const SizedBox(height: 48),
                          const Icon(Icons.cloud_off, size: 48, color: AppTheme.textSecondary),
                          const SizedBox(height: 12),
                          Text(prov.error ?? 'Pull to refresh',
                              style: const TextStyle(color: AppTheme.textSecondary)),
                        ]),
                )
              else ...[
                _StatSection(title: 'Device', rows: [
                  _StatRow('Connected', st.deviceConnected ? 'Yes' : 'No',
                      st.deviceConnected ? AppTheme.success : Colors.red),
                  _StatRow('Clients', '${st.deviceConnectedClients}'),
                ]),
                const SizedBox(height: 12),
                _StatSection(title: 'Session', rows: [
                  if (st.session != null) ...[
                    _StatRow('ID', '${st.session!.sessionId.substring(0, 8)}…'),
                    _StatRow('Status', st.session!.status,
                        st.session!.status == 'LIVE' ? AppTheme.success : Colors.orange),
                  ] else
                    _StatRow('Session', 'None'),
                ]),
                const SizedBox(height: 12),
                _StatSection(title: 'Ingestion', rows: [
                  _StatRow('Accepted packets', '${st.acceptedPackets}'),
                  _StatRow('Sequence gaps', '${st.sequenceGaps}',
                      st.sequenceGaps > 0 ? Colors.orange : null),
                  _StatRow('Invalid packets', '${st.invalidPackets}',
                      st.invalidPackets > 0 ? Colors.red : null),
                  _StatRow('Duplicates', '${st.duplicatePackets}'),
                ]),
                const SizedBox(height: 12),
                _StatSection(title: 'Storage', rows: [
                  _StatRow('Persisted packets', '${st.persistedPackets}'),
                  _StatRow('Healthy', st.storageHealthy ? 'Yes' : 'No',
                      st.storageHealthy ? AppTheme.success : Colors.red),
                  _StatRow('Degraded', st.storageDegraded ? 'Yes' : 'No',
                      st.storageDegraded ? Colors.red : null),
                ]),
                const SizedBox(height: 12),
                _StatSection(title: 'Live stream', rows: [
                  _StatRow('Clinician clients', '${st.liveConnectedClients}'),
                ]),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => prov.refreshStatus(),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Refresh'),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _StatSection extends StatelessWidget {
  final String title;
  final List<_StatRow> rows;
  const _StatSection({required this.title, required this.rows});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.textSecondary)),
          const SizedBox(height: 8),
          ...rows,
        ],
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _StatRow(this.label, this.value, [this.valueColor]);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        Expanded(
          child: Text(label,
              style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
        ),
        Text(value,
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: valueColor ?? AppTheme.textPrimary)),
      ]),
    );
  }
}

// ──────────────────────────────────────────────────────────────────────
// History tab
// ──────────────────────────────────────────────────────────────────────

class _HistoryTab extends StatelessWidget {
  const _HistoryTab();

  @override
  Widget build(BuildContext context) {
    return Consumer<ObjectiveProvider>(
      builder: (context, prov, _) {
        return RefreshIndicator(
          onRefresh: () => prov.loadSessionHistory(),
          child: prov.sessionHistory.isEmpty
              ? const Center(child: Text('No sessions yet', style: TextStyle(color: AppTheme.textSecondary)))
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: prov.sessionHistory.length,
                  separatorBuilder: (ctx, i) => const SizedBox(height: 8),
                  itemBuilder: (_, i) => _SessionTile(prov.sessionHistory[i]),
                ),
        );
      },
    );
  }
}

class _SessionTile extends StatelessWidget {
  final ObjectiveSession session;
  const _SessionTile(this.session);

  @override
  Widget build(BuildContext context) {
    Color statusColor;
    switch (session.status) {
      case 'LIVE':
        statusColor = AppTheme.success;
      case 'COMPLETED':
        statusColor = AppTheme.textSecondary;
      default:
        statusColor = Colors.orange;
    }

    final start = DateTime.fromMillisecondsSinceEpoch(session.createdAtMs);
    final completedMs = session.completedAtMs;
    final end = completedMs != null
        ? DateTime.fromMillisecondsSinceEpoch(completedMs)
        : null;
    final duration = end?.difference(start);

    return AppCard(
      padding: const EdgeInsets.all(14),
      onTap: () => context.push('/objective/replay/${Uri.encodeComponent(session.sessionId)}'),
      child: Row(children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              '${session.sessionId.substring(0, 12)}…',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
            ),
            const SizedBox(height: 2),
            Text(
              _fmt(start),
              style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
            ),
            if (duration != null)
              Text(
                'Duration: ${_fmtDuration(duration)}',
                style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
              ),
          ]),
        ),
        Text(
          session.status,
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: statusColor),
        ),
        const SizedBox(width: 6),
        const Icon(Icons.play_circle_outline_rounded, color: AppTheme.primary, size: 22),
      ]),
    );
  }

  String _fmt(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} '
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  String _fmtDuration(Duration d) {
    if (d.inHours > 0) return '${d.inHours}h ${d.inMinutes.remainder(60)}m';
    if (d.inMinutes > 0) return '${d.inMinutes}m ${d.inSeconds.remainder(60)}s';
    return '${d.inSeconds}s';
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner(this.message);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
      ),
      child: Row(children: [
        const Icon(Icons.error_outline, size: 14, color: Colors.red),
        const SizedBox(width: 6),
        Expanded(
          child: Text(message, style: const TextStyle(fontSize: 12, color: Colors.red)),
        ),
      ]),
    );
  }
}
