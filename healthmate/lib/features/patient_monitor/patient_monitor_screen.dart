import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/patient_observation.dart';
import '../../providers/patient_stream_provider.dart';
import 'mock_live_tab.dart';

// Restrained palette shared with the clinician workstation.
const _canvas = Color(0xFFF4F7FA);
const _ink = Color(0xFF172B3D);
const _teal = Color(0xFF087B78);
const _muted = Color(0xFF5D7082);
const _blue = Color(0xFF245FA4);
const _line = Color(0xFFDCE3EA);

String _hms(DateTime utc) => DateFormat('HH:mm:ss').format(toIst(utc));
String _hm(DateTime utc) => DateFormat('HH:mm').format(toIst(utc));
String _dayHm(DateTime utc) => DateFormat('EEE d MMM, HH:mm').format(toIst(utc));

String _fmt(double? v, Metric m) {
  if (v == null) return '—';
  final digits = switch (m) {
    Metric.chestMovement || Metric.wristMovement => 3,
    Metric.ecgHr10 || Metric.ppgPulse10 || Metric.skinTemp || Metric.eda => 1,
    _ => 1,
  };
  return v.toStringAsFixed(digits);
}

/// Patient companion monitoring tab: Today (live) and Trends, both reading
/// the one shared [PatientStreamProvider].
class PatientMonitorScreen extends StatefulWidget {
  const PatientMonitorScreen({super.key});

  @override
  State<PatientMonitorScreen> createState() => _PatientMonitorScreenState();
}

class _PatientMonitorScreenState extends State<PatientMonitorScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
        (_) => context.read<PatientStreamProvider>().ensureStarted());
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: _canvas,
        appBar: AppBar(
          backgroundColor: _canvas,
          title: GestureDetector(
            // Presenter controls are deliberately hidden from ordinary use.
            onLongPress: () => _showPresenterSheet(context),
            child: const Text('Monitor'),
          ),
          actions: [
            IconButton(
              tooltip: 'Wearable device (hardware)',
              icon: const Icon(Icons.sensors_rounded, color: _teal),
              onPressed: () => context.push('/patient/device'),
            ),
          ],
          bottom: const TabBar(
            labelColor: _teal,
            unselectedLabelColor: _muted,
            indicatorColor: _teal,
            tabs: [Tab(text: 'Today'), Tab(text: 'Trends'), Tab(text: 'Live')],
          ),
        ),
        body: Consumer<PatientStreamProvider>(
          builder: (context, p, _) {
            if (p.error != null) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(p.error!, style: const TextStyle(color: _muted)),
                ),
              );
            }
            if (!p.ready) return const Center(child: CircularProgressIndicator());
            return const TabBarView(
              physics: NeverScrollableScrollPhysics(),
              children: [_TodayView(), _TrendsView(), MockLiveTab()],
            );
          },
        ),
      ),
    );
  }
}

// ═══════════════════════════════ Today ═════════════════════════════════════

class _TodayView extends StatelessWidget {
  const _TodayView();

  @override
  Widget build(BuildContext context) {
    final p = context.watch<PatientStreamProvider>();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        _StatusCard(p: p),
        const SizedBox(height: 12),
        _HeartRateCard(p: p),
        const SizedBox(height: 12),
        _MeasurementGrid(p: p),
        const SizedBox(height: 12),
        _AvailabilityCard(p: p),
        const SizedBox(height: 12),
        _AssessmentsCard(p: p),
      ],
    );
  }
}

class _Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const _Panel({required this.child, this.padding = const EdgeInsets.all(16)});

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _line),
        ),
        child: child,
      );
}

class _StatusCard extends StatelessWidget {
  final PatientStreamProvider p;
  const _StatusCard({required this.p});

  @override
  Widget build(BuildContext context) {
    final (label, color) = p.ended
        ? ('Recording ended', _muted)
        : p.live
            ? ('Sensors recording', _teal)
            : ('Updates paused', const Color(0xFFB7791F));
    final devices = p.fixture.openingDevices;
    String dev(String k) => p.ended ? 'Recording ended' : _cap(devices[k] ?? 'unknown');

    return _Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.fixture.patientDisplay,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700, color: _ink)),
              const SizedBox(height: 2),
              const Text('Fictional case · prepared observations',
                  style: TextStyle(fontSize: 12, color: _muted)),
            ]),
          ),
          _Pill(label: label, color: color, pulsing: p.live),
        ]),
        const SizedBox(height: 12),
        Text(
          p.ended
              ? 'Latest recorded data · ${_dayHm(p.cursorUtc)} IST'
              : 'Last updated ${DateFormat('EEE d MMM').format(toIst(p.cursorUtc))}, '
                  '${_hms(p.cursorUtc)}',
          key: const ValueKey('asOf'),
          style: const TextStyle(fontSize: 13, color: _ink),
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: _DeviceChip(name: 'Chest sensor', state: dev('chest'), ok: !p.ended)),
          const SizedBox(width: 8),
          Expanded(child: _DeviceChip(name: 'Wrist sensor', state: dev('wrist'), ok: !p.ended)),
        ]),
      ]),
    );
  }

  static String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

class _Pill extends StatelessWidget {
  final String label;
  final Color color;
  final bool pulsing;
  const _Pill({required this.label, required this.color, this.pulsing = false});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(label,
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w600, color: color)),
        ]),
      );
}

class _DeviceChip extends StatelessWidget {
  final String name;
  final String state;
  final bool ok;
  const _DeviceChip({required this.name, required this.state, required this.ok});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: _canvas,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(children: [
          Icon(ok ? Icons.check_circle_rounded : Icons.stop_circle_outlined,
              size: 16, color: ok ? _teal : _muted),
          const SizedBox(width: 6),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600, color: _ink)),
              Text(state, style: const TextStyle(fontSize: 11, color: _muted)),
            ]),
          ),
        ]),
      );
}

class _HeartRateCard extends StatelessWidget {
  final PatientStreamProvider p;
  const _HeartRateCard({required this.p});

  @override
  Widget build(BuildContext context) {
    final hr10 = p.latest[Metric.ecgHr10];
    final pulse10 = p.latest[Metric.ppgPulse10];
    final hrMin = p.latest[Metric.ecgHr];
    final lagS = hr10 == null
        ? null
        : (p.cursorSec - hr10.eventEnd.difference(p.fixture.originUtc).inSeconds)
            .floor();

    return _Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.favorite_rounded, size: 18, color: _teal),
          SizedBox(width: 6),
          Text('Heart rate',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _ink)),
        ]),
        const SizedBox(height: 2),
        const Text('How many times your heart beats per minute, from the chest sensor.',
            style: TextStyle(fontSize: 12, color: _muted)),
        const SizedBox(height: 10),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(
            hr10?.isAvailable == true ? _fmt(hr10!.value, Metric.ecgHr10) : '—',
            key: const ValueKey('hr10Value'),
            style: const TextStyle(
                fontSize: 44, height: 1, fontWeight: FontWeight.w700, color: _ink),
          ),
          const Padding(
            padding: EdgeInsets.only(left: 6, bottom: 4),
            child: Text('bpm', style: TextStyle(fontSize: 16, color: _muted)),
          ),
          const Spacer(),
          if (pulse10?.isAvailable == true)
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              const Text('Pulse at wrist', style: TextStyle(fontSize: 11, color: _muted)),
              Text('${_fmt(pulse10!.value, Metric.ppgPulse10)} bpm',
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w600, color: _blue)),
            ]),
        ]),
        const SizedBox(height: 6),
        if (hr10 != null)
          Text(
            'Average of the last 10 seconds (${_hms(hr10.eventStart)}–${_hms(hr10.eventEnd)})'
            '${lagS != null && !p.ended ? ' · updated ${lagS}s ago' : ''}',
            key: const ValueKey('hr10Window'),
            style: const TextStyle(fontSize: 12, color: _muted),
          ),
        if (hrMin != null)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              hrMin.isAvailable
                  ? 'Last full minute: ${_fmt(hrMin.value, Metric.ecgHr)} bpm '
                      '(${_hm(hrMin.eventStart)}–${_hm(hrMin.eventEnd)})'
                  : 'Last full minute: no reading (${hrMin.status.label}) · ${_hm(hrMin.eventStart)}',
              key: const ValueKey('hrMinute'),
              style: const TextStyle(fontSize: 12, color: _muted),
            ),
          ),
        const SizedBox(height: 14),
        SizedBox(height: 170, child: _LiveRateChart(p: p)),
        const SizedBox(height: 6),
        const Row(children: [
          _Legend(color: _teal, label: 'Heart (chest)'),
          SizedBox(width: 14),
          _Legend(color: _blue, label: 'Pulse (wrist)', dashed: true),
          Spacer(),
          Text('Last 5 minutes',
              style: TextStyle(fontSize: 11, color: _muted)),
        ]),
      ]),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  final bool dashed;
  const _Legend({required this.color, required this.label, this.dashed = false});

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
            width: 14,
            height: 3,
            color: dashed ? color.withValues(alpha: 0.6) : color),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(fontSize: 11, color: _muted)),
      ]);
}

class _LiveRateChart extends StatelessWidget {
  final PatientStreamProvider p;
  const _LiveRateChart({required this.p});

  @override
  Widget build(BuildContext context) {
    final rates = p.recentRates;
    if (rates.isEmpty) {
      return const Center(
          child: Text('Waiting for the first 10-s window',
              style: TextStyle(color: _muted)));
    }
    final lastEnd = rates.last.endSec.toDouble();
    final maxX = math.max(p.cursorSec, lastEnd);
    final minX = maxX - 300;

    List<FlSpot> spots(double? Function(RateWindow) f) {
      final out = <FlSpot>[];
      int? prevSlot;
      for (final w in rates) {
        // Missing slot or missing value = gap, never bridged.
        if (prevSlot != null && w.slot != prevSlot + 1) out.add(FlSpot.nullSpot);
        final v = f(w);
        out.add(v == null ? FlSpot.nullSpot : FlSpot(w.endSec.toDouble(), v));
        prevSlot = w.slot;
      }
      return out;
    }

    final all = [
      for (final w in rates) ...[w.ecgHr, w.ppgPulse]
    ].whereType<double>();
    final lo = math.min(60.0, ((all.reduce(math.min) - 5) / 10).floor() * 10.0);
    final hi = math.max(100.0, ((all.reduce(math.max) + 5) / 10).ceil() * 10.0);

    return LineChart(
      duration: Duration.zero,
      LineChartData(
        minX: minX,
        maxX: maxX,
        minY: lo,
        maxY: hi,
        clipData: const FlClipData.all(),
        lineTouchData: const LineTouchData(enabled: false),
        gridData: FlGridData(
          drawVerticalLine: true,
          verticalInterval: 60,
          horizontalInterval: 10,
          getDrawingHorizontalLine: (_) => const FlLine(color: _line, strokeWidth: 1),
          getDrawingVerticalLine: (_) => const FlLine(color: _line, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              interval: 10,
              getTitlesWidget: (v, _) => Text('${v.round()}',
                  style: const TextStyle(fontSize: 10, color: _muted)),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              interval: 60,
              minIncluded: false,
              maxIncluded: false,
              getTitlesWidget: (v, _) => Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(_hm(p.fixture.atSec(v)),
                    style: const TextStyle(fontSize: 10, color: _muted)),
              ),
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots((w) => w.ppgPulse),
            color: _blue.withValues(alpha: 0.6),
            barWidth: 2,
            dashArray: [5, 4],
            dotData: const FlDotData(show: false),
          ),
          LineChartBarData(
            spots: spots((w) => w.ecgHr),
            color: _teal,
            barWidth: 2.5,
            dotData: FlDotData(
              show: true,
              getDotPainter: (s, a, b, c) => FlDotCirclePainter(
                  radius: 2.5, color: _teal, strokeWidth: 0),
            ),
          ),
        ],
      ),
    );
  }
}

class _MeasurementGrid extends StatelessWidget {
  final PatientStreamProvider p;
  const _MeasurementGrid({required this.p});

  // Same signals as the hardware screen (PPG, GSR, IMU, temperature), shown
  // as the accepted 1-minute measurements the stream actually delivers.
  static const _cards = [
    ('Pulse at your wrist (PPG)', Icons.watch_rounded, [Metric.ppgPulse], 2.0, 10.0),
    ('Skin response (GSR)', Icons.water_drop_outlined, [Metric.eda], 0.1, 1.0),
    ('Movement', Icons.directions_walk_rounded,
        [Metric.chestMovement, Metric.wristMovement], 0.01, 0.05),
    ('Wrist skin temperature', Icons.thermostat_rounded, [Metric.skinTemp], 0.1, 0.5),
  ];

  static const explain = {
    Metric.ppgPulse:
        'Your pulse measured with light at the wrist. It usually follows your heart rate closely.',
    Metric.eda: 'Tiny changes in skin moisture at the wrist. This is not a stress score.',
    Metric.chestMovement:
        'How much your chest and wrist moved each minute. Lower means less movement.',
    Metric.skinTemp:
        'Temperature of the skin under the wrist sensor. This is not your body temperature.',
  };

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      for (final (label, icon, metrics, yStep, minSpan) in _cards) ...[
        _MetricChartCard(
            p: p, label: label, icon: icon, metrics: metrics, yStep: yStep, minSpan: minSpan),
        const SizedBox(height: 12),
      ],
    ]);
  }
}

class _MetricChartCard extends StatelessWidget {
  final PatientStreamProvider p;
  final String label;
  final IconData icon;
  final List<Metric> metrics;
  final double yStep;
  final double minSpan;
  const _MetricChartCard({
    required this.p,
    required this.label,
    required this.icon,
    required this.metrics,
    required this.yStep,
    required this.minSpan,
  });

  static const _windowMin = 30;

  @override
  Widget build(BuildContext context) {
    final to = p.completedMinutes;
    final from = math.max(0, to - _windowMin);
    final base = p.minutes.isEmpty ? 0 : p.minutes.first.m;
    final rows = [
      for (var m = from; m < to; m++)
        if (m - base >= 0 && m - base < p.minutes.length) p.minutes[m - base],
    ];

    final values = [
      for (final r in rows)
        for (final m in metrics) r.valueOf(m)
    ].whereType<double>();
    double lo = 0, hi = 1;
    if (values.isNotEmpty) {
      final dLo = values.reduce(math.min), dHi = values.reduce(math.max);
      final mid = (dLo + dHi) / 2;
      final half = math.max((dHi - dLo) / 2 * 1.3, minSpan / 2);
      lo = ((mid - half) / yStep).floor() * yStep;
      hi = ((mid + half) / yStep).ceil() * yStep;
      if (metrics.first == Metric.chestMovement || metrics.first == Metric.eda) {
        lo = math.max(0, lo);
      }
    }
    // Gridlines/labels on round multiples of a step, so the axis reads cleanly.
    final yInterval = yStep * math.max(1, ((hi - lo) / yStep / 3).ceil());
    lo = (lo / yInterval).floor() * yInterval;
    hi = math.max((hi / yInterval).ceil() * yInterval, lo + yInterval);
    final digits = yInterval >= 1 ? 0 : yInterval >= 0.1 ? 1 : 2;

    final colors = [
      metrics.first.source == ObsSource.chest ? _teal : _blue,
      _blue,
    ];

    return _Panel(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, size: 16, color: colors.first),
          const SizedBox(width: 6),
          Expanded(
            child: Text(label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _ink)),
          ),
          const Text('Last 30 minutes',
              style: TextStyle(fontSize: 11, color: _muted)),
        ]),
        const SizedBox(height: 2),
        Text(_MeasurementGrid.explain[metrics.first] ?? '',
            style: const TextStyle(fontSize: 12, color: _muted, height: 1.35)),
        const SizedBox(height: 8),
        Wrap(spacing: 18, runSpacing: 4, children: [
          for (final (i, m) in metrics.indexed) _latestValue(m, metrics.length > 1, colors[i]),
        ]),
        const SizedBox(height: 10),
        SizedBox(
          height: 110,
          child: rows.isEmpty
              ? const Center(child: Text('No data yet', style: TextStyle(color: _muted)))
              : LineChart(
                  duration: Duration.zero,
                  LineChartData(
                    minX: (to - _windowMin).toDouble(),
                    maxX: to.toDouble(),
                    minY: lo,
                    maxY: hi,
                    clipData: const FlClipData.all(),
                    lineTouchData: const LineTouchData(enabled: false),
                    gridData: FlGridData(
                      horizontalInterval: yInterval,
                      verticalInterval: 10,
                      getDrawingHorizontalLine: (_) => const FlLine(color: _line, strokeWidth: 1),
                      getDrawingVerticalLine: (_) => const FlLine(color: _line, strokeWidth: 1),
                    ),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(),
                      rightTitles: const AxisTitles(),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 40,
                          interval: yInterval,
                          getTitlesWidget: (v, _) => Text(v.toStringAsFixed(digits),
                              style: const TextStyle(fontSize: 10, color: _muted)),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 20,
                          interval: 10,
                          minIncluded: false,
                          maxIncluded: false,
                          getTitlesWidget: (v, _) => Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(_hm(p.fixture.atSec(v * 60)),
                                style: const TextStyle(fontSize: 10, color: _muted)),
                          ),
                        ),
                      ),
                    ),
                    lineBarsData: [
                      for (final (i, m) in metrics.indexed)
                        LineChartBarData(
                          spots: [
                            for (final r in rows)
                              r.valueOf(m) == null
                                  ? FlSpot.nullSpot // unavailable minute = gap
                                  : FlSpot(r.m + 1.0, r.valueOf(m)!),
                          ],
                          color: colors[i],
                          barWidth: 2,
                          dashArray: i > 0 ? [5, 4] : null,
                          dotData: FlDotData(
                            show: true,
                            getDotPainter: (s, a, b, c) => FlDotCirclePainter(
                                radius: 2, color: colors[i], strokeWidth: 0),
                          ),
                        ),
                    ],
                  ),
                ),
        ),
      ]),
    );
  }

  Widget _latestValue(Metric metric, bool showName, Color color) {
    final o = p.latest[metric];
    final last = p.lastAccepted[metric];
    final ok = o?.isAvailable == true;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (showName)
        Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 10, height: 3, color: color),
          const SizedBox(width: 4),
          Text(metric == Metric.chestMovement ? 'Chest' : 'Wrist',
              style: const TextStyle(fontSize: 11, color: _muted)),
        ]),
      Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(ok ? _fmt(o!.value, metric) : 'Unavailable',
            key: ValueKey('tile-${metric.name}'),
            style: TextStyle(
                fontSize: ok ? 22 : 15, fontWeight: FontWeight.w700, color: ok ? _ink : _muted)),
        if (ok)
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 2),
            child: Text(metric.unit, style: const TextStyle(fontSize: 12, color: _muted)),
          ),
      ]),
      Text(
        o == null
            ? 'No data'
            : ok
                ? '${_hm(o.eventStart)}–${_hm(o.eventEnd)}'
                : '${o.status.label}${last != null ? ' · last ${_hm(last.eventEnd)}' : ''}',
        style: const TextStyle(fontSize: 11, color: _muted),
      ),
    ]);
  }
}

class _AvailabilityCard extends StatelessWidget {
  final PatientStreamProvider p;
  const _AvailabilityCard({required this.p});

  @override
  Widget build(BuildContext context) {
    final to = p.completedMinutes;
    final cov = p.coverage(to - 60, to);
    return _Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Did the sensors record? · last hour',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _ink)),
        const SizedBox(height: 10),
        _CoverageBar(label: 'Chest sensor', f: cov.chestRecorded, color: _teal),
        _CoverageBar(label: 'Wrist sensor', f: cov.wristRecorded, color: _blue),
        _CoverageBar(label: 'Wrist data in', f: cov.wristAccess, color: _blue),
        const Text('100% means the sensor recorded the whole time.',
            style: TextStyle(fontSize: 11, color: _muted)),
      ]),
    );
  }
}

class _CoverageBar extends StatelessWidget {
  final String label;
  final double f;
  final Color color;
  const _CoverageBar({required this.label, required this.f, required this.color});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(children: [
          SizedBox(
              width: 110,
              child: Text(label, style: const TextStyle(fontSize: 12, color: _muted))),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: f.clamp(0, 1).toDouble(),
                minHeight: 6,
                color: color,
                backgroundColor: _line,
              ),
            ),
          ),
          SizedBox(
            width: 52,
            child: Text('${(f * 100).toStringAsFixed(f >= 0.999 && f < 1 ? 2 : 1)}%',
                textAlign: TextAlign.right,
                style: const TextStyle(fontSize: 12, color: _ink)),
          ),
        ]),
      );
}

class _AssessmentsCard extends StatelessWidget {
  final PatientStreamProvider p;
  const _AssessmentsCard({required this.p});

  @override
  Widget build(BuildContext context) {
    final done = p.fixture.assessments
        .where((a) => a.availableAtMin * 60 <= p.cursorSec)
        .toList()
        .reversed;
    return _Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Your seated check sessions',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _ink)),
        const SizedBox(height: 2),
        const Text('Your heart rate while sitting quietly for 5 minutes.',
            style: TextStyle(fontSize: 12, color: _muted)),
        const SizedBox(height: 8),
        for (final a in done)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(children: [
              const Icon(Icons.task_alt_rounded, size: 16, color: _teal),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${a.id} · ${_dayHm(p.fixture.atSec(a.recordingStartMin * 60))}–'
                  '${_hm(p.fixture.atSec(a.recordingEndMin * 60))}',
                  style: const TextStyle(fontSize: 12, color: _ink),
                ),
              ),
              Text(
                a.ecgHrMedianBpm == null
                    ? '—'
                    : '${a.ecgHrMedianBpm!.round()} bpm',
                style: const TextStyle(fontSize: 12, color: _muted),
              ),
            ]),
          ),
        const Divider(height: 18, color: _line),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => context.push('/patient/checkins'),
            icon: const Icon(Icons.edit_note_rounded, size: 18),
            label: const Text('Check-ins'),
            style: OutlinedButton.styleFrom(foregroundColor: _teal),
          ),
        ),
      ]),
    );
  }
}

// ═══════════════════════════════ Trends ════════════════════════════════════

class _TrendsView extends StatefulWidget {
  const _TrendsView();

  @override
  State<_TrendsView> createState() => _TrendsViewState();
}

class _TrendsViewState extends State<_TrendsView>
    with AutomaticKeepAliveClientMixin {
  TrendRange _range = TrendRange.day;
  TrendMetric _metric = TrendMetric.heartRate;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final p = context.watch<PatientStreamProvider>();
    final s = p.trend(_range, _metric);
    final cov = s.coverage;
    final available = s.values.values.first.whereType<double>().length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        SegmentedButton<TrendRange>(
          segments: [
            for (final r in TrendRange.values)
              ButtonSegment(value: r, label: Text(r.label)),
          ],
          selected: {_range},
          showSelectedIcon: false,
          onSelectionChanged: (v) => setState(() => _range = v.first),
        ),
        const SizedBox(height: 10),
        Wrap(spacing: 8, children: [
          for (final m in TrendMetric.values)
            ChoiceChip(
              label: Text(m.label),
              selected: m == _metric,
              selectedColor: _teal.withValues(alpha: 0.14),
              onSelected: (_) => setState(() => _metric = m),
            ),
        ]),
        const SizedBox(height: 12),
        _Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${_metric.label} (${_metric.unit})',
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w700, color: _ink)),
            const SizedBox(height: 2),
            Text(
              switch (_metric) {
                TrendMetric.heartRate =>
                  'Heart rate from the chest sensor and pulse from the wrist sensor.',
                TrendMetric.movement => 'How much your chest and wrist moved. Lower means less movement.',
                TrendMetric.skinTemp =>
                  'Skin temperature at the wrist. This is not your body temperature.',
              },
              style: const TextStyle(fontSize: 12, color: _muted),
            ),
            const SizedBox(height: 2),
            Text(
              '${_dayHm(p.fixture.atSec(s.fromMin * 60))} – '
              '${s.toMin - s.fromMin > 60 ? _dayHm(p.fixture.atSec(s.toMin * 60)) : _hm(p.fixture.atSec(s.toMin * 60))} IST',
              style: const TextStyle(fontSize: 12, color: _muted),
            ),
            const SizedBox(height: 12),
            SizedBox(height: 220, child: _TrendChart(p: p, s: s)),
            const SizedBox(height: 8),
            Wrap(spacing: 14, runSpacing: 4, children: [
              for (final (i, m) in _metric.lines.indexed)
                _Legend(
                    color: i == 0 ? _teal : _blue,
                    label: switch (m) {
                      Metric.ecgHr => 'Heart (chest)',
                      Metric.ppgPulse => 'Pulse (wrist)',
                      Metric.chestMovement => 'Chest',
                      Metric.wristMovement => 'Wrist',
                      Metric.skinTemp => 'Wrist skin',
                      _ => m.label,
                    },
                    dashed: i > 0),
            ]),
            const SizedBox(height: 8),
            Text(
              s.binMin == 1
                  ? 'Each dot is one minute. A gap in the line means no reading for that time.'
                  : 'Each point is the typical value over ${s.binMin} minutes. '
                      'A gap in the line means no reading for that time.',
              style: const TextStyle(fontSize: 11, color: _muted),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        _Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('How much was recorded in this period',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _ink)),
            const SizedBox(height: 10),
            _CoverageBar(label: 'Chest sensor', f: cov.chestRecorded, color: _teal),
            _CoverageBar(label: 'Chest data in', f: cov.chestAccess, color: _teal),
            _CoverageBar(label: 'Wrist sensor', f: cov.wristRecorded, color: _blue),
            _CoverageBar(label: 'Wrist data in', f: cov.wristAccess, color: _blue),
            const SizedBox(height: 2),
            Text(
              '$available of ${s.binStarts.length} '
              '${s.binMin == 1 ? 'minutes' : '${s.binMin}-minute periods'} have a reading.',
              style: const TextStyle(fontSize: 11, color: _muted),
            ),
          ]),
        ),
      ],
    );
  }
}

class _TrendChart extends StatelessWidget {
  final PatientStreamProvider p;
  final TrendSeries s;
  const _TrendChart({required this.p, required this.s});

  @override
  Widget build(BuildContext context) {
    final all = s.values.values.expand((l) => l).whereType<double>();
    if (all.isEmpty) {
      return const Center(child: Text('No data in range', style: TextStyle(color: _muted)));
    }
    final dataLo = all.reduce(math.min), dataHi = all.reduce(math.max);
    final raw = math.max(dataHi - dataLo, dataHi.abs() * 0.02 + 0.004) / 4;
    final mag = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
    final yInterval = [1.0, 2.0, 2.5, 5.0, 10.0]
            .map((k) => k * mag)
            .firstWhere((v) => v >= raw, orElse: () => 10 * mag);
    final lo = (dataLo / yInterval).floor() * yInterval - yInterval / 2;
    final hi = (dataHi / yInterval).ceil() * yInterval + yInterval / 2;
    final yDigits = yInterval >= 1 ? 0 : (-(math.log(yInterval) / math.ln10).floor()).clamp(0, 3);
    final minX = s.fromMin.toDouble();
    final maxX = s.toMin.toDouble();
    final span = maxX - minX;
    final xInterval = span <= 60
        ? 15.0
        : span <= 1440
            ? 240.0
            : 1440.0;
    final fmt = span <= 1440 ? DateFormat('HH:mm') : DateFormat('d MMM');

    LineChartBarData bar(List<double?> vals, Color color, bool dashed) =>
        LineChartBarData(
          spots: [
            for (final (i, v) in vals.indexed)
              v == null
                  ? FlSpot.nullSpot
                  : FlSpot(s.binStarts[i] + s.binMin / 2, v),
          ],
          color: color,
          barWidth: dashed ? 1.6 : 2,
          dashArray: dashed ? [5, 4] : null,
          dotData: FlDotData(show: s.binMin == 1 && vals.length <= 60, getDotPainter: (a, b, c, d) => FlDotCirclePainter(radius: 1.6, color: color, strokeWidth: 0)),
        );

    return LineChart(
      duration: Duration.zero,
      LineChartData(
        minX: minX,
        maxX: maxX,
        minY: lo,
        maxY: hi,
        clipData: const FlClipData.all(),
        lineTouchData: const LineTouchData(enabled: false),
        gridData: FlGridData(
          verticalInterval: xInterval,
          horizontalInterval: yInterval,
          getDrawingHorizontalLine: (_) => const FlLine(color: _line, strokeWidth: 1),
          getDrawingVerticalLine: (_) => const FlLine(color: _line, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 38,
              interval: yInterval,
              minIncluded: false,
              maxIncluded: false,
              getTitlesWidget: (v, meta) => Text(v.toStringAsFixed(yDigits),
                  style: const TextStyle(fontSize: 10, color: _muted)),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              interval: xInterval,
              minIncluded: false,
              maxIncluded: false,
              getTitlesWidget: (v, _) => Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(fmt.format(toIst(p.fixture.atSec(v * 60))),
                    style: const TextStyle(fontSize: 10, color: _muted)),
              ),
            ),
          ),
        ),
        lineBarsData: [
          for (final (i, m) in s.values.keys.indexed)
            bar(s.values[m]!, i == 0 ? _teal : _blue, i > 0),
        ],
      ),
    );
  }
}

// ═════════════════════════ Presenter controls ══════════════════════════════

void _showPresenterSheet(BuildContext context) {
  final p = context.read<PatientStreamProvider>();
  if (!p.ready) return;
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => ChangeNotifierProvider.value(
      value: p,
      child: Consumer<PatientStreamProvider>(
        builder: (ctx, p, _) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Presenter playback',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _ink)),
                const SizedBox(height: 4),
                Text(
                  'Course time ${_hms(p.cursorUtc)} IST · m${(p.cursorSec / 60).floor()} · '
                  '${p.speed.toStringAsFixed(p.speed % 1 == 0 ? 0 : 1)}× · '
                  '${p.ended ? 'ended' : p.presenterPaused ? 'paused' : 'playing'}',
                  style: const TextStyle(fontSize: 12, color: _muted),
                ),
                const SizedBox(height: 14),
                Row(children: [
                  const Text('Speed', style: TextStyle(color: _ink)),
                  const SizedBox(width: 12),
                  for (final v in const [1.0, 2.0, 6.0])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: v == p.speed
                          ? FilledButton(
                              onPressed: () => p.setSpeed(v),
                              child: Text('${v.toInt()}×'))
                          : OutlinedButton(
                              onPressed: () => p.setSpeed(v),
                              child: Text('${v.toInt()}×')),
                    ),
                ]),
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  FilledButton.tonalIcon(
                    onPressed: p.ended
                        ? null
                        : () => p.setPresenterPaused(!p.presenterPaused),
                    icon: Icon(p.presenterPaused ? Icons.play_arrow_rounded : Icons.pause_rounded),
                    label: Text(p.presenterPaused ? 'Resume playback' : 'Pause playback'),
                  ),
                  OutlinedButton(
                    onPressed: () => p.reset(p.fixture.openingMin),
                    child: const Text('Reset to 08:00'),
                  ),
                  OutlinedButton(
                    onPressed: () => p.reset(4333),
                    child: const Text('Start at 08:13'),
                  ),
                ]),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
