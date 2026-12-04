import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../providers/objective_provider.dart' show SignalPoint;
import '../../shared/widgets/app_card.dart';
import 'package:fl_chart/fl_chart.dart';

// ─────────────────────────────────────────────────────────────────────────
// Simulated live wearable signals for the screen-recorded demo.
//
// Two nodes, as in the real system:
//   chest — ECG, IMU (motion)
//   wrist — PPG (red + IR), GSR, IMU (motion), temperature
//
// Signals model a healthy adult sitting at rest: ~70 bpm sinus rhythm with
// respiratory sinus arrhythmia, PPG pulses following each beat after a pulse
// transit delay, a slowly drifting skin conductance with occasional small
// spontaneous responses, near-still IMU (~1 g) with rare small wrist
// movements, and a stable wrist skin temperature. Nothing is read from hardware.
// ─────────────────────────────────────────────────────────────────────────

class MockLiveSignalsProvider extends ChangeNotifier {
  // Display sample rates (Hz) and rolling windows (s) per chart.
  static const _ecgHz = 200.0, _ecgWin = 6.0;
  static const _ppgHz = 50.0, _ppgWin = 8.0;
  static const _gsrHz = 4.0, _gsrWin = 30.0;
  static const _imuHz = 25.0, _imuWin = 10.0;
  static const _tempHz = 1.0, _tempWin = 60.0;
  static const _pttS = 0.22; // ECG R-peak → wrist pulse arrival

  final _rng = math.Random(14);

  /// 'none' | 'WAITING' | 'LIVE'
  String sessionStatus = 'none';
  bool get isLive => sessionStatus == 'LIVE';
  bool get hasSession => sessionStatus != 'none';
  bool loading = false;

  final ecg = <SignalPoint>[];
  final ppgRed = <SignalPoint>[];
  final ppgIr = <SignalPoint>[];
  final gsr = <SignalPoint>[];
  final imuChest = <SignalPoint>[];
  final imuWrist = <SignalPoint>[];
  final tempWrist = <SignalPoint>[];

  Timer? _timer;
  final Stopwatch _sw = Stopwatch();
  double _t = 0; // simulated seconds since Start
  double _nextEcg = 0, _nextPpg = 0, _nextGsr = 0, _nextImu = 0, _nextTemp = 0;

  // Beat schedule (R-peak times, s) and the RR that precedes each.
  final _beats = <double>[];
  final _rrs = <double>[];

  // Spontaneous skin-conductance responses: (onset s, amplitude µS).
  final _scrs = <(double, double)>[];
  double _nextScr = 0;

  // Small wrist movements: (onset s, duration s, amplitude g).
  final _moves = <(double, double, double)>[];
  double _nextMove = 0;

  // Slow random walks.
  double _gsrTonic = 3.42, _tempWristBase = 32.16; // µS (tinyGSR), °C (TMP117)

  /// Heart rate from the most recent completed beat interval (bpm).
  double? get currentHr {
    for (var i = _beats.length - 1; i >= 1; i--) {
      if (_beats[i] <= _t) return 60 / _rrs[i];
    }
    return null;
  }

  /// Pulse arrives at the wrist one transit time after each heartbeat.
  double? get currentPulse {
    for (var i = _beats.length - 1; i >= 1; i--) {
      if (_beats[i] + _pttS <= _t) return 60 / _rrs[i];
    }
    return null;
  }

  /// Spread of acceleration over the last 2 s (g) — descriptive only.
  static double? movementSpread(List<SignalPoint> buf) {
    if (buf.length < 10) return null;
    final cutoff = buf.last.tMs - 2000;
    final v = [for (final p in buf) if (p.tMs >= cutoff) p.value];
    final mean = v.reduce((a, b) => a + b) / v.length;
    final varr = v.map((x) => (x - mean) * (x - mean)).reduce((a, b) => a + b) / v.length;
    return math.sqrt(varr);
  }

  double get simSeconds => _t;

  Future<void> start() async {
    if (hasSession) return;
    loading = true;
    sessionStatus = 'WAITING';
    notifyListeners();
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (sessionStatus != 'WAITING') return;
    _reset();
    loading = false;
    sessionStatus = 'LIVE';
    _sw
      ..reset()
      ..start();
    _timer = Timer.periodic(const Duration(milliseconds: 66), (_) => _tick());
    notifyListeners();
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    _sw.stop();
    loading = false;
    sessionStatus = 'none';
    notifyListeners();
  }

  void _reset() {
    for (final b in [ecg, ppgRed, ppgIr, gsr, imuChest, imuWrist, tempWrist]) {
      b.clear();
    }
    _t = 0;
    _nextEcg = _nextPpg = _nextGsr = _nextImu = _nextTemp = 0;
    _beats
      ..clear()
      ..add(0.35);
    _rrs
      ..clear()
      ..add(0.86);
    _scrs.clear();
    _moves.clear();
    _nextScr = 8 + _rng.nextDouble() * 10;
    _nextMove = 6 + _rng.nextDouble() * 8;
  }

  double _gauss() {
    // Box–Muller
    final u1 = math.max(_rng.nextDouble(), 1e-12), u2 = _rng.nextDouble();
    return math.sqrt(-2 * math.log(u1)) * math.cos(2 * math.pi * u2);
  }

  /// Instantaneous heart rate (bpm): resting ~70 with respiratory sinus
  /// arrhythmia (15 breaths/min) and a slow drift.
  double _hr(double t) =>
      70 + 3.0 * math.sin(2 * math.pi * 0.25 * t) + 2.0 * math.sin(2 * math.pi * t / 47);

  void _extendBeats(double until) {
    while (_beats.last < until + 1.5) {
      final last = _beats.last;
      final rr = 60 / _hr(last) + 0.012 * _gauss();
      _beats.add(last + rr);
      _rrs.add(rr);
    }
    // Drop beats far in the past.
    while (_beats.length > 3 && _beats[1] < until - _ecgWin - 3) {
      _beats.removeAt(0);
      _rrs.removeAt(0);
    }
  }

  static double _g(double x, double mu, double sigma) =>
      math.exp(-0.5 * math.pow((x - mu) / sigma, 2));

  /// One PQRST complex in millivolts at time `d` from the R peak.
  static double _pqrst(double d, double rr) {
    final qt = 0.40 * math.sqrt(rr); // Bazett-like QT scaling
    return 0.12 * _g(d, -0.18, 0.025) // P
        - 0.10 * _g(d, -0.035, 0.009) // Q
        + 1.15 * _g(d, 0.0, 0.011) // R
        - 0.22 * _g(d, 0.035, 0.011) // S
        + 0.30 * _g(d, qt * 0.68, 0.055); // T
  }

  /// One fingertip/wrist PPG pulse shape (normalised) at time `d` from arrival.
  static double _pulse(double d) =>
      1.0 * _g(d, 0.12, 0.065) + 0.32 * _g(d, 0.36, 0.075);

  double _ecgAt(double t) {
    var mv = 0.0;
    for (var i = 0; i < _beats.length; i++) {
      final d = t - _beats[i];
      if (d > -0.4 && d < 0.7) mv += _pqrst(d, _rrs[i]);
    }
    mv += 0.04 * math.sin(2 * math.pi * 0.25 * t + 0.6); // respiration baseline
    mv += 0.008 * _gauss();
    return mv; // millivolts
  }

  double _ppgAc(double t) {
    var v = 0.0;
    for (final b in _beats) {
      final d = t - (b + _pttS);
      if (d > -0.15 && d < 0.9) v += _pulse(d);
    }
    return v;
  }

  double _gsrAt(double t) {
    var scr = 0.0;
    for (final (t0, amp) in _scrs) {
      final d = t - t0;
      if (d > 0 && d < 25) scr += amp * (1 - math.exp(-d / 0.9)) * math.exp(-d / 5.5);
    }
    return _gsrTonic + scr + 0.003 * _gauss();
  }

  double _wristMoveAt(double t) {
    var m = 0.0;
    for (final (t0, dur, amp) in _moves) {
      final d = t - t0;
      if (d > 0 && d < dur) {
        m += amp * math.sin(math.pi * d / dur) * (0.6 + 0.4 * math.sin(2 * math.pi * 2.2 * d));
      }
    }
    return m;
  }

  void _tick() {
    final target = _sw.elapsedMicroseconds / 1e6;
    // If the page was hidden for a while, skip ahead instead of back-filling.
    if (target - _t > 10) {
      _t = target - 0.1;
      _nextEcg = _nextPpg = _nextGsr = _nextImu = _nextTemp = _t;
      for (final b in [ecg, ppgRed, ppgIr, gsr, imuChest, imuWrist, tempWrist]) {
        b.clear();
      }
      _beats
        ..clear()
        ..add(_t + 0.3);
      _rrs
        ..clear()
        ..add(0.86);
    }
    _extendBeats(target);

    // Schedule spontaneous events.
    while (_nextScr < target) {
      _scrs.add((_nextScr, 0.05 + _rng.nextDouble() * 0.08));
      _nextScr += 25 + _rng.nextDouble() * 35;
    }
    _scrs.removeWhere((e) => e.$1 < target - 40);
    while (_nextMove < target) {
      _moves.add((_nextMove, 1.0 + _rng.nextDouble() * 1.5, 0.05 + _rng.nextDouble() * 0.10));
      _nextMove += 18 + _rng.nextDouble() * 30;
    }
    _moves.removeWhere((e) => e.$1 + e.$2 < target - 2);

    for (; _nextEcg <= target; _nextEcg += 1 / _ecgHz) {
      ecg.add(SignalPoint(_nextEcg * 1000, _ecgAt(_nextEcg)));
    }
    for (; _nextPpg <= target; _nextPpg += 1 / _ppgHz) {
      final t = _nextPpg;
      final ac = _ppgAc(t);
      final resp = math.sin(2 * math.pi * 0.25 * t);
      ppgRed.add(SignalPoint(t * 1000, 38200 + 420 * ac + 90 * resp + 6 * _gauss()));
      ppgIr.add(SignalPoint(t * 1000, 52600 + 760 * ac + 140 * resp + 8 * _gauss()));
    }
    for (; _nextGsr <= target; _nextGsr += 1 / _gsrHz) {
      _gsrTonic = (_gsrTonic + 0.0012 * _gauss()).clamp(3.2, 3.7); // slow wander
      gsr.add(SignalPoint(_nextGsr * 1000, _gsrAt(_nextGsr)));
    }
    for (; _nextImu <= target; _nextImu += 1 / _imuHz) {
      final t = _nextImu;
      // Chest: still, with breathing motion.
      imuChest.add(SignalPoint(
          t * 1000, 1.0 + 0.004 * math.sin(2 * math.pi * 0.25 * t) + 0.0025 * _gauss()));
      // Wrist: still, with occasional small hand movements.
      imuWrist.add(SignalPoint(t * 1000, 1.0 + _wristMoveAt(t) + 0.004 * _gauss()));
    }
    for (; _nextTemp <= target; _nextTemp += 1 / _tempHz) {
      _tempWristBase += 0.003 * _gauss();
      _tempWristBase = _tempWristBase.clamp(32.0, 32.35);
      tempWrist.add(SignalPoint(_nextTemp * 1000, _tempWristBase + 0.008 * _gauss()));
    }
    _t = target;

    _trim(ecg, _ecgWin);
    _trim(ppgRed, _ppgWin);
    _trim(ppgIr, _ppgWin);
    _trim(gsr, _gsrWin);
    _trim(imuChest, _imuWin);
    _trim(imuWrist, _imuWin);
    _trim(tempWrist, _tempWin);
    notifyListeners();
  }

  static void _trim(List<SignalPoint> buf, double windowS) {
    if (buf.isEmpty) return;
    final cutoff = buf.last.tMs - windowS * 1000;
    var i = 0;
    while (i < buf.length && buf[i].tMs < cutoff) {
      i++;
    }
    if (i > 0) buf.removeRange(0, i);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

// ─── UI: same layout as the hardware screen's Live tab, explained for patients

class MockLiveTab extends StatelessWidget {
  const MockLiveTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<MockLiveSignalsProvider>(
      builder: (context, prov, _) {
        final hr = prov.currentHr, pulse = prov.currentPulse;
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _MockSessionControlCard(prov: prov),
              const SizedBox(height: 16),
              if (prov.isLive) ...[
                const _HowToRead(),
                const SizedBox(height: 16),
                const _NodeHeader(
                  icon: Icons.favorite_border_rounded,
                  title: 'Chest sensor',
                  subtitle: 'Heartbeat (ECG) and chest movement',
                ),
                _LiveChart(
                  title: 'Heartbeat (ECG)',
                  explain: 'The electrical signal of your heart. Each tall spike is one heartbeat.',
                  icon: Icons.monitor_heart_outlined,
                  color: const Color(0xFFE53935),
                  points: prov.ecg,
                  windowS: 6,
                  xStepS: 2,
                  yUnit: 'mV',
                  fixedMin: -0.5,
                  fixedMax: 1.5,
                  yStep: 0.5,
                  yDigits: 1,
                  headline: hr == null ? '—' : hr.toStringAsFixed(0),
                  headlineUnit: 'bpm',
                  headlineCaption: 'heart rate',
                ),
                const SizedBox(height: 12),
                _movementChart(
                  prov.imuChest,
                  title: 'Chest movement',
                  explain: 'How much your upper body is moving. A flat line means very little movement.',
                  color: const Color(0xFF1E88E5),
                ),
                const SizedBox(height: 24),
                const _NodeHeader(
                  icon: Icons.watch_outlined,
                  title: 'Wrist sensor',
                  subtitle: 'Pulse (PPG), skin response, movement and skin temperature',
                ),
                _LiveChart(
                  title: 'Pulse wave (PPG) · red light',
                  explain: 'Light shining into the skin picks up each pulse of blood. Each hump is one heartbeat reaching your wrist.',
                  icon: Icons.water_drop_outlined,
                  color: const Color(0xFFFF7043),
                  points: prov.ppgRed,
                  windowS: 8,
                  xStepS: 2,
                  yUnit: 'light level',
                  minSpan: 400,
                  yThousands: true,
                  headline: pulse == null ? '—' : pulse.toStringAsFixed(0),
                  headlineUnit: 'bpm',
                  headlineCaption: 'pulse',
                ),
                const SizedBox(height: 12),
                _LiveChart(
                  title: 'Pulse wave (PPG) · infrared light',
                  explain: 'The same pulse, seen with infrared light.',
                  icon: Icons.water_drop_outlined,
                  color: const Color(0xFF8E24AA),
                  points: prov.ppgIr,
                  windowS: 8,
                  xStepS: 2,
                  yUnit: 'light level',
                  minSpan: 600,
                  yThousands: true,
                  headline: pulse == null ? '—' : pulse.toStringAsFixed(0),
                  headlineUnit: 'bpm',
                  headlineCaption: 'pulse',
                ),
                const SizedBox(height: 12),
                _LiveChart(
                  title: 'Skin response (GSR)',
                  explain: 'Tiny changes in skin moisture. Small, slow bumps are common. This is not a stress score.',
                  icon: Icons.touch_app_outlined,
                  color: const Color(0xFF00897B),
                  points: prov.gsr,
                  windowS: 30,
                  xStepS: 10,
                  yUnit: 'µS',
                  minSpan: 0.3,
                  yDigits: 1,
                  headline: prov.gsr.isEmpty ? '—' : prov.gsr.last.value.toStringAsFixed(2),
                  headlineUnit: 'µS',
                  headlineCaption: 'skin conductance',
                ),
                const SizedBox(height: 12),
                _movementChart(
                  prov.imuWrist,
                  title: 'Wrist movement',
                  explain: 'How much your hand and arm are moving. Spikes are moments when you moved.',
                  color: const Color(0xFF3949AB),
                ),
                const SizedBox(height: 12),
                _LiveChart(
                  title: 'Wrist skin temperature',
                  explain: 'Temperature of the skin under the wrist sensor. This is not your body temperature.',
                  icon: Icons.thermostat_outlined,
                  color: const Color(0xFFF57C00),
                  points: prov.tempWrist,
                  windowS: 60,
                  xStepS: 15,
                  yUnit: '°C',
                  minSpan: 0.4,
                  yDigits: 1,
                  headline: prov.tempWrist.isEmpty
                      ? '—'
                      : prov.tempWrist.last.value.toStringAsFixed(1),
                  headlineUnit: '°C',
                  headlineCaption: 'skin',
                ),
              ] else if (!prov.hasSession) ...[
                const SizedBox(height: 32),
                const Center(
                  child: Column(children: [
                    Icon(Icons.sensors_off, size: 64, color: AppTheme.textSecondary),
                    SizedBox(height: 12),
                    Text('No active session', style: TextStyle(color: AppTheme.textSecondary)),
                    SizedBox(height: 4),
                    Text('Press Start to see your live signals',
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

  static Widget _movementChart(List<SignalPoint> pts,
      {required String title, required String explain, required Color color}) {
    final spread = MockLiveSignalsProvider.movementSpread(pts);
    final label = spread == null
        ? '—'
        : spread < 0.012
            ? 'Little'
            : spread < 0.04
                ? 'Some'
                : 'More';
    return _LiveChart(
      title: title,
      explain: explain,
      icon: Icons.open_with_rounded,
      color: color,
      points: pts,
      windowS: 10,
      xStepS: 2,
      yUnit: 'g',
      minSpan: 0.1,
      yDigits: 2,
      headline: label,
      headlineUnit: '',
      headlineCaption: 'movement now',
    );
  }
}

class _HowToRead extends StatelessWidget {
  const _HowToRead();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFE8F4F3),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.info_outline_rounded, size: 18, color: Color(0xFF087B78)),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'These lines are your signals as they come in. They move from right to left: '
              'the right edge is now, and the bottom shows how many seconds ago.',
              style: TextStyle(fontSize: 12, height: 1.4, color: AppTheme.textPrimary),
            ),
          ),
        ]),
      );
}

class _NodeHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const _NodeHeader({required this.icon, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 10),
        child: Row(children: [
          Icon(icon, size: 20, color: AppTheme.textPrimary),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
              Text(subtitle,
                  style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
            ]),
          ),
        ]),
      );
}

/// Scrolling live chart with a time axis (seconds ago → now) and a labelled
/// value axis.
class _LiveChart extends StatelessWidget {
  final String title;
  final String explain;
  final IconData icon;
  final Color color;
  final List<SignalPoint> points;
  final double windowS;
  final double xStepS;
  final String yUnit;
  final double? fixedMin, fixedMax, yStep, minSpan;
  final int yDigits;
  final bool yThousands;
  final String headline;
  final String headlineUnit;
  final String headlineCaption;

  const _LiveChart({
    required this.title,
    required this.explain,
    required this.icon,
    required this.color,
    required this.points,
    required this.windowS,
    required this.xStepS,
    required this.yUnit,
    this.fixedMin,
    this.fixedMax,
    this.yStep,
    this.minSpan,
    this.yDigits = 0,
    this.yThousands = false,
    required this.headline,
    required this.headlineUnit,
    required this.headlineCaption,
  });

  static double _niceStep(double raw) {
    if (raw <= 0) return 1;
    final mag = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
    for (final k in [1.0, 2.0, 5.0, 10.0]) {
      if (k * mag >= raw) return k * mag;
    }
    return 10 * mag;
  }

  String _fmtY(double v) => yThousands
      ? '${(v / 1000).toStringAsFixed(1)}k'
      : v.toStringAsFixed(yDigits);

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
              const SizedBox(height: 2),
              Text(explain,
                  style: const TextStyle(
                      fontSize: 12, height: 1.35, color: AppTheme.textSecondary)),
            ]),
          ),
          const SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(headline,
                  style: TextStyle(
                      fontSize: 22, height: 1, fontWeight: FontWeight.w700, color: color)),
              if (headlineUnit.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(left: 3, bottom: 1),
                  child: Text(headlineUnit,
                      style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
                ),
            ]),
            const SizedBox(height: 3),
            Text(headlineCaption,
                style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
          ]),
        ]),
        const SizedBox(height: 12),
        SizedBox(height: 130, child: points.length < 2 ? _waiting() : _chart()),
        const SizedBox(height: 2),
        Padding(
          padding: const EdgeInsets.only(left: 44),
          child: Text('Time (seconds ago)  ·  values in $yUnit',
              style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary)),
        ),
      ]),
    );
  }

  Widget _waiting() => const Center(
      child: Text('Waiting for data…',
          style: TextStyle(fontSize: 11, color: AppTheme.textSecondary)));

  Widget _chart() {
    final lastT = points.last.tMs;
    final spots = [
      for (final p in points) FlSpot((p.tMs - lastT) / 1000, p.value),
    ];

    double lo, hi, step;
    if (fixedMin != null && fixedMax != null) {
      lo = fixedMin!;
      hi = fixedMax!;
      step = yStep ?? _niceStep((hi - lo) / 3);
    } else {
      var dLo = spots.first.y, dHi = spots.first.y;
      for (final s in spots) {
        if (s.y < dLo) dLo = s.y;
        if (s.y > dHi) dHi = s.y;
      }
      final span = math.max(dHi - dLo, minSpan ?? 0);
      final mid = (dHi + dLo) / 2;
      step = _niceStep(span * 1.2 / 3);
      lo = ((mid - span * 0.6) / step).floor() * step;
      hi = ((mid + span * 0.6) / step).ceil() * step;
    }

    const axisStyle = TextStyle(fontSize: 10, color: AppTheme.textSecondary);
    return LineChart(
      duration: Duration.zero,
      LineChartData(
        minX: -windowS,
        maxX: 0,
        minY: lo,
        maxY: hi,
        clipData: const FlClipData.all(),
        lineTouchData: const LineTouchData(enabled: false),
        gridData: FlGridData(
          horizontalInterval: step,
          verticalInterval: xStepS,
          getDrawingHorizontalLine: (_) => const FlLine(color: Color(0x14000000), strokeWidth: 1),
          getDrawingVerticalLine: (_) => const FlLine(color: Color(0x0F000000), strokeWidth: 1),
        ),
        borderData: FlBorderData(
          show: true,
          border: const Border(
            left: BorderSide(color: Color(0x33000000)),
            bottom: BorderSide(color: Color(0x33000000)),
          ),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 14,
              getTitlesWidget: (v, m) => const SizedBox.shrink(),
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              interval: step,
              getTitlesWidget: (v, meta) => Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Text(_fmtY(v), style: axisStyle, textAlign: TextAlign.right),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 20,
              interval: xStepS,
              getTitlesWidget: (v, meta) {
                final s = (-v).round();
                return Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(s == 0 ? 'now' : '${s}s', style: axisStyle),
                );
              },
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            color: color,
            barWidth: 1.8,
            dotData: const FlDotData(show: false),
          ),
        ],
      ),
    );
  }
}

class _MockSessionControlCard extends StatelessWidget {
  final MockLiveSignalsProvider prov;
  const _MockSessionControlCard({required this.prov});

  @override
  Widget build(BuildContext context) {
    final (statusColor, statusText) = switch (prov.sessionStatus) {
      'LIVE' => (AppTheme.success, 'LIVE'),
      'WAITING' => (Colors.orange, 'Waiting for device…'),
      _ => (AppTheme.textSecondary, 'No session'),
    };
    const connectedColor = AppTheme.success;

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 10,
              height: 10,
              decoration: const BoxDecoration(color: connectedColor, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            const Text(
              'ESP32 connected',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: connectedColor),
            ),
            const SizedBox(width: 6),
            const Text('· chest + wrist',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
            const Spacer(),
            if (prov.loading)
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
                onPressed: prov.loading || prov.hasSession ? null : prov.start,
                icon: const Icon(Icons.play_arrow),
                label: const Text('Start'),
                style: FilledButton.styleFrom(backgroundColor: AppTheme.success),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                onPressed: prov.loading || !prov.isLive ? null : prov.stop,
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
