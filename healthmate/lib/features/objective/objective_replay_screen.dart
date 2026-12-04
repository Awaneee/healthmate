import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/objective_analysis.dart';
import '../../models/objective_packet.dart';
import '../../providers/objective_provider.dart';
import '../../repositories/objective_repository.dart';
import '../../shared/widgets/app_card.dart';
import 'analysis_widgets.dart';
import 'objective_monitoring_screen.dart' show SignalChart;

/// Synchronized playback of a recorded ESP32 session, backed by the objective
/// backend's replay manifest + packet-window APIs.
class ObjectiveReplayScreen extends StatefulWidget {
  final String sessionId;
  const ObjectiveReplayScreen({super.key, required this.sessionId});

  @override
  State<ObjectiveReplayScreen> createState() => _ObjectiveReplayScreenState();
}

class _ObjectiveReplayScreenState extends State<ObjectiveReplayScreen> {
  static const double _viewportMs = 10000;
  static const double _chunkMs = 30000; // backend allows up to 60 s per window
  static const Duration _tick = Duration(milliseconds: 250);

  late final ObjectiveRepository _repo;
  ReplayManifest? _manifest;
  String? _error;

  /// Start of the visible 10 s window on the replay timeline.
  double _cursorMs = 0;
  bool _playing = false;
  double _speed = 1;
  Timer? _timer;

  final Map<int, List<ReplayPacket>> _chunks = {};
  final Set<int> _loadingChunks = {};

  // Feature-extraction results (analysis branch of the objective backend).
  static const double _analysisChunkMs = 60000; // backend max per request
  FinalSessionAnalysis? _finalAnalysis;
  bool _loadingFinal = true;
  final Map<int, List<AnalysisWindowResult>> _analysisChunks = {};
  final Set<int> _loadingAnalysis = {};

  @override
  void initState() {
    super.initState();
    _repo = context.read<ObjectiveProvider>().repository;
    _loadManifest();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  double get _maxCursor => math.max(0, (_manifest?.durationMs ?? 0) - _viewportMs);

  Future<void> _loadManifest() async {
    try {
      final manifest = await _repo.getReplayManifest(widget.sessionId);
      if (!mounted) return;
      setState(() => _manifest = manifest);
      _ensureChunks();
      _loadFinalAnalysis();
    } catch (e) {
      if (mounted) setState(() => _error = 'Could not load this recording. Is the sensor server running?');
    }
  }

  Future<void> _loadFinalAnalysis() async {
    try {
      final analysis = await _repo.getFinalAnalysis(widget.sessionId);
      if (mounted) setState(() => _finalAnalysis = analysis);
    } catch (_) {
      // Older backends have no analysis endpoints; the card shows "no analysis".
    } finally {
      if (mounted) setState(() => _loadingFinal = false);
    }
  }

  void _ensureAnalysis() {
    final i = (_cursorMs / _analysisChunkMs).floor();
    for (final c in [i, i + 1]) {
      if (_analysisChunks.containsKey(c) || _loadingAnalysis.contains(c)) continue;
      if (c * _analysisChunkMs > (_manifest?.durationMs ?? 0)) continue;
      _loadingAnalysis.add(c);
      _repo.getAnalysisWindows(widget.sessionId, c * _analysisChunkMs, _analysisChunkMs).then((windows) {
        if (mounted) setState(() => _analysisChunks[c] = windows);
      }).catchError((Object _) {
        if (mounted) setState(() => _analysisChunks[c] = const []);
      }).whenComplete(() => _loadingAnalysis.remove(c));
    }
  }

  /// The analysis window covering the middle of the visible chart range.
  AnalysisWindowResult? get _currentAnalysis {
    final t = _cursorMs + _viewportMs / 2;
    final c = (t / _analysisChunkMs).floor();
    for (final chunk in [c, c - 1, c + 1]) {
      for (final w in _analysisChunks[chunk] ?? const <AnalysisWindowResult>[]) {
        if (w.replayStartMs <= t && t < w.replayEndMs) return w;
      }
    }
    return null;
  }

  /// Fetches the chunks covering the current window, plus one ahead for playback.
  void _ensureChunks() {
    _ensureAnalysis();
    final first = (_cursorMs / _chunkMs).floor();
    final last = ((_cursorMs + _viewportMs * 2) / _chunkMs).floor();
    for (var i = first; i <= last; i++) {
      if (_chunks.containsKey(i) || _loadingChunks.contains(i)) continue;
      if (i * _chunkMs > (_manifest?.durationMs ?? 0)) continue;
      _loadingChunks.add(i);
      _repo.getReplayPackets(widget.sessionId, i * _chunkMs, _chunkMs).then((packets) {
        if (!mounted) return;
        setState(() {
          _chunks[i] = packets;
          _loadingChunks.remove(i);
        });
      }).catchError((Object _) {
        if (!mounted) return;
        setState(() {
          _loadingChunks.remove(i);
          _error = 'Some replay data failed to load.';
        });
      });
    }
  }

  void _seek(double ms) {
    setState(() => _cursorMs = ms.clamp(0, _maxCursor).toDouble());
    _ensureChunks();
  }

  void _togglePlay() {
    if (_playing) {
      _timer?.cancel();
      setState(() => _playing = false);
      return;
    }
    if (_cursorMs >= _maxCursor) _seek(0);
    setState(() => _playing = true);
    _timer = Timer.periodic(_tick, (_) {
      final next = _cursorMs + _tick.inMilliseconds * _speed;
      if (next >= _maxCursor) {
        _timer?.cancel();
        setState(() {
          _cursorMs = _maxCursor;
          _playing = false;
        });
        return;
      }
      _seek(next);
    });
  }

  List<ReplayPacket> get _visiblePackets {
    final from = _cursorMs;
    final to = _cursorMs + _viewportMs;
    final first = (from / _chunkMs).floor();
    final last = (to / _chunkMs).floor();
    return [
      for (var i = first; i <= last; i++)
        ...?_chunks[i]?.where((p) => p.replayT0Ms >= from && p.replayT0Ms < to),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final manifest = _manifest;
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(title: const Text('Session Replay')),
      body: _error != null && manifest == null
          ? _Message(icon: Icons.cloud_off_rounded, text: _error!)
          : manifest == null
              ? const Center(child: CircularProgressIndicator())
              : manifest.packetCount == 0
                  ? const _Message(icon: Icons.inbox_rounded, text: 'This session has no stored sensor data.')
                  : _buildReplay(manifest),
    );
  }

  Widget _buildReplay(ReplayManifest manifest) {
    final signals = _Signals.fromPackets(_visiblePackets);
    final current = _currentAnalysis;
    final waiting = _loadingChunks.isNotEmpty ? 'Loading…' : 'No data in this window';

    return Column(children: [
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          children: [
            _SummaryCard(sessionId: widget.sessionId, manifest: manifest),
            const SizedBox(height: 16),
            SessionAnalysisCard(analysis: _finalAnalysis, loading: _loadingFinal),
            const SizedBox(height: 16),
            WindowAnalysisCard(window: current, rangeLabel: current == null
                ? '${_fmt(_cursorMs)}–${_fmt(_cursorMs + _viewportMs)}'
                : '${_fmt(current.replayStartMs)}–${_fmt(current.replayEndMs)}'),
            const SizedBox(height: 16),
            SignalChart(title: 'ECG (raw ADC)', color: const Color(0xFFE53935), points: signals.ecg, unit: 'counts',
                emptyLabel: signals.ecgLeadsOff > 0 ? 'ECG leads off — electrodes were not attached' : waiting),
            const SizedBox(height: 12),
            SignalChart(title: 'PPG — Red', color: const Color(0xFFFF7043), points: signals.ppgRed, unit: 'counts', emptyLabel: waiting),
            const SizedBox(height: 12),
            SignalChart(title: 'PPG — IR', color: const Color(0xFF8E24AA), points: signals.ppgIr, unit: 'counts', emptyLabel: waiting),
            const SizedBox(height: 12),
            SignalChart(title: 'GSR (raw)', color: const Color(0xFF00897B), points: signals.gsr, unit: 'counts', emptyLabel: waiting),
            const SizedBox(height: 12),
            SignalChart(title: 'IMU Magnitude', color: const Color(0xFF1E88E5), points: signals.imu, unit: 'g', emptyLabel: waiting),
            const SizedBox(height: 12),
            SignalChart(title: 'Temperature', color: const Color(0xFFFFA000), points: signals.temp, unit: '°C', emptyLabel: waiting),
          ],
        ),
      ),
      _buildControls(manifest),
    ]);
  }

  Widget _buildControls(ReplayManifest manifest) {
    final maxCursor = _maxCursor;
    return Container(
      padding: EdgeInsets.fromLTRB(16, 10, 16, 12 + MediaQuery.paddingOf(context).bottom),
      decoration: const BoxDecoration(
        color: AppTheme.cardBg,
        border: Border(top: BorderSide(color: AppTheme.divider)),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Text(_fmt(_cursorMs), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          Expanded(
            child: Stack(alignment: Alignment.center, children: [
              // Gap markers on the timeline.
              if (manifest.durationMs > 0)
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: LayoutBuilder(
                      builder: (_, c) => Stack(children: [
                        for (final g in manifest.gapReplayMs)
                          Positioned(
                            left: (g / manifest.durationMs).clamp(0.0, 1.0) * c.maxWidth,
                            top: c.maxHeight / 2 + 8,
                            child: Container(width: 2, height: 6, color: AppTheme.warning),
                          ),
                      ]),
                    ),
                  ),
                ),
              Slider(
                value: maxCursor == 0 ? 0 : _cursorMs.clamp(0, maxCursor),
                max: maxCursor == 0 ? 1 : maxCursor,
                onChanged: maxCursor == 0 ? null : _seek,
              ),
            ]),
          ),
          Text(_fmt(manifest.durationMs), style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
        ]),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          IconButton(
            tooltip: 'Back 10 s',
            icon: const Icon(Icons.replay_10_rounded),
            onPressed: () => _seek(_cursorMs - 10000),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            onPressed: _togglePlay,
            icon: Icon(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
            label: Text(_playing ? 'Pause' : 'Play'),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Forward 10 s',
            icon: const Icon(Icons.forward_10_rounded),
            onPressed: () => _seek(_cursorMs + 10000),
          ),
          const SizedBox(width: 8),
          PopupMenuButton<double>(
            tooltip: 'Playback speed',
            initialValue: _speed,
            onSelected: (v) => setState(() => _speed = v),
            itemBuilder: (_) => [
              for (final v in const [0.5, 1.0, 2.0, 4.0])
                PopupMenuItem(value: v, child: Text('${_speedLabel(v)} speed')),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(_speedLabel(_speed),
                  style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.primary)),
            ),
          ),
        ]),
      ]),
    );
  }

  static String _speedLabel(double v) => '${v == v.roundToDouble() ? v.toInt() : v}×';

  static String _fmt(double ms) {
    final total = (ms / 1000).floor();
    final m = total ~/ 60;
    final s = total % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}

/// Signal series for one replay window, split at known discontinuities so
/// charts never draw a line across missing data.
class _Signals {
  final List<SignalPoint> ecg = [];
  final List<SignalPoint> ppgRed = [];
  final List<SignalPoint> ppgIr = [];
  final List<SignalPoint> gsr = [];
  final List<SignalPoint> imu = [];
  final List<SignalPoint> temp = [];
  int ecgLeadsOff = 0;

  _Signals.fromPackets(List<ReplayPacket> packets) {
    ReplayPacket? previous;
    for (final p in packets) {
      final discontinuity = previous != null &&
          (p.hasGap || p.bootId != previous.bootId || p.epochId != previous.epochId);
      previous = p;

      void add(List<SignalPoint> out, Iterable<(int, double)> samples) {
        var first = true;
        for (final (dtUs, value) in samples) {
          out.add(SignalPoint(p.replayT0Ms + dtUs / 1000.0, value, breakBefore: first && discontinuity));
          first = false;
        }
      }

      ecgLeadsOff += p.raw.ecg.where((s) => s.leadsOff).length;
      add(ecg, p.raw.ecg.where((s) => !s.leadsOff).map((s) => (s.dtUs, s.adc.toDouble())));
      add(ppgRed, p.raw.ppg.map((s) => (s.dtUs, s.red.toDouble())));
      add(ppgIr, p.raw.ppg.map((s) => (s.dtUs, s.ir.toDouble())));
      add(gsr, p.raw.gsr.map((s) => (s.dtUs, s.raw.toDouble())));
      add(imu, p.raw.imu.map((s) => (s.dtUs, s.magnitude)));
      add(temp, p.raw.temp.map((s) => (s.dtUs, s.celsius)));
    }
  }
}

class _SummaryCard extends StatelessWidget {
  final String sessionId;
  final ReplayManifest manifest;
  const _SummaryCard({required this.sessionId, required this.manifest});

  @override
  Widget build(BuildContext context) {
    final started = manifest.firstReceivedAtMs == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(manifest.firstReceivedAtMs!);
    final gaps = manifest.ingestionGapEvents + manifest.historyGapEvents;
    final missing = manifest.ingestionMissingPackets + manifest.historyMissingPackets;

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.sensorColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.history_rounded, color: AppTheme.sensorColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Recording ${sessionId.substring(0, 8)}',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
              if (started != null)
                Text(_fmtDate(started), style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
            ]),
          ),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          _Stat(label: 'Duration', value: _ObjectiveReplayScreenState._fmt(manifest.durationMs)),
          _Stat(label: 'Packets', value: '${manifest.packetCount}'),
          _Stat(label: 'Gaps', value: '$gaps', color: gaps > 0 ? AppTheme.warning : AppTheme.success),
          _Stat(label: 'Reboots', value: '${math.max(0, manifest.bootCount - 1)}'),
        ]),
        if (missing > 0) ...[
          const SizedBox(height: 10),
          Text('$missing packets were lost in transit or storage; charts break the line at those points.',
              style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary, height: 1.4)),
        ],
      ]),
    );
  }

  static String _fmtDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')} '
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;
  const _Stat({required this.label, required this.value, this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: color ?? AppTheme.textPrimary)),
        Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
      ]),
    );
  }
}

class _Message extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Message({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 44, color: AppTheme.textSecondary),
          const SizedBox(height: 12),
          Text(text, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.textSecondary)),
        ]),
      ),
    );
  }
}
