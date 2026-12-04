import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../models/patient_observation.dart';
import '../services/patient_stream/patient_stream_source.dart';

/// Which data source drives the patient Monitor tab.
///
/// On this demo branch the default is the prepared fictional case (seeded
/// Today/Trends data and the simulated Live tab). The real ESP32/objective
/// backend screen can still be selected with
/// `--dart-define=PATIENT_STREAM_SOURCE=device`, or on web with
/// `?stream=device` in the URL (before the `#`). Optional presenter
/// defaults: `speed` (e.g. 6) and `start` (course minute, e.g. 4333).
class PatientStreamConfig {
  static const _defineSource =
      String.fromEnvironment('PATIENT_STREAM_SOURCE', defaultValue: 'fixture');
  static const _defineSpeed = String.fromEnvironment('PATIENT_STREAM_SPEED');
  static const _defineStart = String.fromEnvironment('PATIENT_STREAM_START');

  static Map<String, String> get _query {
    if (!kIsWeb) return const {};
    try {
      return Uri.base.queryParameters;
    } catch (_) {
      return const {};
    }
  }

  static bool get fixtureMode =>
      (_query['stream'] ?? _defineSource).toLowerCase() == 'fixture';
  static double get initialSpeed =>
      double.tryParse(_query['speed'] ?? _defineSpeed) ?? 1;
  static int? get initialStartMin =>
      int.tryParse(_query['start'] ?? _defineStart);
}

enum TrendRange {
  hour('1 h', 60, 1),
  day('24 h', 1440, 5),
  course('Course', 1 << 30, 15);

  final String label;
  final int spanMin;
  final int binMin;
  const TrendRange(this.label, this.spanMin, this.binMin);
}

enum TrendMetric {
  heartRate('Heart rate', 'bpm', [Metric.ecgHr, Metric.ppgPulse]),
  movement('Movement', 'g', [Metric.chestMovement, Metric.wristMovement]),
  skinTemp('Skin temp', '°C', [Metric.skinTemp]);

  final String label;
  final String unit;
  final List<Metric> lines;
  const TrendMetric(this.label, this.unit, this.lines);
}

class TrendSeries {
  final int fromMin; // inclusive
  final int toMin; // exclusive
  final int binMin;
  final List<int> binStarts;
  final Map<Metric, List<double?>> values; // per line, per bin (null = gap)
  final Coverage coverage;
  const TrendSeries(this.fromMin, this.toMin, this.binMin, this.binStarts,
      this.values, this.coverage);
}

/// Seconds actually recorded / delivered within a minute-aligned range,
/// summed from per-minute support (exact for whole-minute ranges).
class Coverage {
  final int minutes;
  final int chestRecordedS, wristRecordedS, chestAccessS, wristAccessS;
  const Coverage(this.minutes, this.chestRecordedS, this.wristRecordedS,
      this.chestAccessS, this.wristAccessS);

  double _f(int s) => minutes == 0 ? 0 : s / (minutes * 60);
  double get chestRecorded => _f(chestRecordedS);
  double get wristRecorded => _f(wristRecordedS);
  double get chestAccess => _f(chestAccessS);
  double get wristAccess => _f(wristAccessS);
}

class PatientStreamProvider extends ChangeNotifier {
  final PatientStreamSource source;
  final double initialSpeed;
  final int? initialStartMin;

  PatientStreamProvider(this.source,
      {this.initialSpeed = 1, this.initialStartMin});

  bool loading = false;
  String? error;
  bool get ready => _initialised;
  bool _initialised = false;

  /// All completed minute summaries up to the cursor (history + revealed tail).
  final List<MinuteRecord> minutes = [];

  /// Latest completed 10-s rate windows (bounded to 30 = 5 minutes).
  final List<RateWindow> recentRates = [];

  final Map<Metric, Observation> latest = {};
  final Map<Metric, Observation> lastAccepted = {};

  double cursorSec = 0;
  bool ended = false;
  bool presenterPaused = false;
  bool _lifecycleSuspended = false;
  int rateEventsReceived = 0;
  int minuteEventsReceived = 0;

  StreamSubscription<StreamEvent>? _sub;
  AppLifecycleListener? _life;
  int _lastNotifiedSecond = -1;

  PatientStreamFixture get fixture => source.fixture;
  double get speed => source.speed;
  bool get live => _initialised && source.running;
  DateTime get cursorUtc => fixture.atSec(cursorSec);

  /// Idempotent: safe to call from every screen's initState.
  Future<void> ensureStarted() async {
    if (_initialised || loading) return;
    loading = true;
    error = null;
    notifyListeners();
    try {
      await source.load();
      _sub = source.events.listen(_onEvent);
      _life = AppLifecycleListener(onStateChange: _onLifecycle);
      source.setSpeed(initialSpeed);
      _hydrate(source.seek(initialStartMin));
      _initialised = true;
      source.start();
    } catch (e) {
      error = 'Could not load monitoring data: $e';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  // ─── Presenter controls (not part of ordinary patient navigation) ───────

  void setPresenterPaused(bool paused) {
    if (!_initialised) return;
    presenterPaused = paused;
    if (paused) {
      source.suspend();
    } else if (!_lifecycleSuspended) {
      source.start();
    }
    cursorSec = source.cursorSec;
    notifyListeners();
  }

  void setSpeed(double speed) {
    source.setSpeed(speed);
    notifyListeners();
  }

  /// Rehydrates at [startMin] (default opening m4320) and resumes playback.
  void reset([int? startMin]) {
    if (!_initialised) return;
    _hydrate(source.seek(startMin));
    if (!presenterPaused && !_lifecycleSuspended) source.start();
    notifyListeners();
  }

  // ─── Event handling ─────────────────────────────────────────────────────

  void _hydrate(StreamSnapshot s) {
    minutes
      ..clear()
      ..addAll(s.minutes);
    recentRates
      ..clear()
      ..addAll(s.recentRates);
    latest.clear();
    lastAccepted.clear();
    rateEventsReceived = 0;
    minuteEventsReceived = 0;
    final now = DateTime.now().toUtc();
    for (final w in recentRates) {
      _record(fixture.rateObservations(w, now));
    }
    // Latest minute values; scan back so "last accepted" is known even when
    // the newest minute is unavailable for a metric.
    for (var i = minutes.length - 1;
        i >= 0 && i >= minutes.length - 240;
        i--) {
      for (final o in fixture.minuteObservations(minutes[i], now)) {
        latest.putIfAbsent(o.metric, () => o);
        if (o.isAvailable) lastAccepted.putIfAbsent(o.metric, () => o);
      }
    }
    cursorSec = s.cursorSec;
    ended = source.ended;
    _bumpCache();
  }

  void _record(List<Observation> obs) {
    for (final o in obs) {
      latest[o.metric] = o;
      if (o.isAvailable) lastAccepted[o.metric] = o;
    }
  }

  void _onEvent(StreamEvent e) {
    switch (e) {
      case RateWindowEvent(:final window, :final observations):
        if (recentRates.isNotEmpty && window.slot <= recentRates.last.slot) {
          return; // duplicate / out of order — never re-add
        }
        recentRates.add(window);
        if (recentRates.length > LocalFixtureStreamSource.recentRateCapacity) {
          recentRates.removeAt(0);
        }
        _record(observations);
        rateEventsReceived++;
        _dirty = true;
      case MinuteEvent(:final record, :final observations):
        if (minutes.isNotEmpty && record.m <= minutes.last.m) return;
        minutes.add(record);
        _record(observations);
        minuteEventsReceived++;
        _bumpCache();
        _dirty = true;
      case ClockEvent(cursorSec: final c, ended: final isEnded):
        cursorSec = c;
        final sec = c.floor();
        final endedChanged = isEnded != ended;
        ended = isEnded;
        if (_dirty || endedChanged || sec != _lastNotifiedSecond) {
          _dirty = false;
          _lastNotifiedSecond = sec;
          notifyListeners();
        }
    }
  }

  bool _dirty = false;

  void _onLifecycle(AppLifecycleState state) {
    if (!_initialised) return;
    // Policy: playback is suspended while the app is hidden/backgrounded and
    // resumes from the saved cursor — no background acquisition is claimed.
    if (state == AppLifecycleState.hidden || state == AppLifecycleState.paused) {
      if (source.running) {
        source.suspend();
        _lifecycleSuspended = true;
      }
    } else if (state == AppLifecycleState.resumed && _lifecycleSuspended) {
      _lifecycleSuspended = false;
      if (!presenterPaused) source.start();
      notifyListeners();
    }
  }

  // ─── Derived views ──────────────────────────────────────────────────────

  int get completedMinutes => minutes.isEmpty ? 0 : minutes.last.m + 1;

  Coverage coverage(int fromMin, int toMin) {
    var n = 0, cr = 0, wr = 0, ca = 0, wa = 0;
    for (final r in minutes) {
      if (r.m < fromMin || r.m >= toMin) continue;
      n++;
      cr += r.chestRecordedS;
      wr += r.wristRecordedS;
      ca += r.chestAccessS;
      wa += r.wristAccessS;
    }
    return Coverage(n, cr, wr, ca, wa);
  }

  int _cacheGen = 0;
  final Map<(TrendRange, TrendMetric), (int, TrendSeries)> _trendCache = {};
  void _bumpCache() => _cacheGen++;

  /// Binned medians of available minute values; empty bins stay null (gap).
  TrendSeries trend(TrendRange range, TrendMetric metric) {
    final key = (range, metric);
    final hit = _trendCache[key];
    if (hit != null && hit.$1 == _cacheGen) return hit.$2;

    final to = completedMinutes;
    final from = (to - range.spanMin).clamp(0, to);
    final bin = range.binMin;
    final firstBin = (from ~/ bin) * bin;
    final starts = <int>[for (var b = firstBin; b < to; b += bin) b];
    final values = <Metric, List<double?>>{};
    final base = minutes.isEmpty ? 0 : minutes.first.m;
    for (final metric in metric.lines) {
      values[metric] = [
        for (final b in starts)
          _median([
            for (var m = b; m < b + bin && m < to; m++)
              if (m >= from && m - base >= 0 && m - base < minutes.length)
                minutes[m - base].valueOf(metric)
          ]),
      ];
    }
    final s = TrendSeries(from, to, bin, starts, values, coverage(from, to));
    _trendCache[key] = (_cacheGen, s);
    return s;
  }

  static double? _median(List<double?> xs) {
    final v = xs.whereType<double>().toList()..sort();
    if (v.isEmpty) return null;
    final mid = v.length ~/ 2;
    return v.length.isOdd ? v[mid] : (v[mid - 1] + v[mid]) / 2;
  }

  @override
  void dispose() {
    _sub?.cancel();
    _life?.dispose();
    source.dispose();
    super.dispose();
  }
}
