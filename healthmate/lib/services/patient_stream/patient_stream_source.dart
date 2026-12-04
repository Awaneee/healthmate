import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart' show rootBundle;

import '../../models/patient_observation.dart';

// ─── Data-access boundary ───────────────────────────────────────────────────
//
// The patient companion's Today/Trends views consume a [PatientStreamSource].
// A real authorised read service would implement this same interface; the
// [LocalFixtureStreamSource] below replaces only the delivery path for the
// prepared fictional case (patient_stream.json). It never touches devices,
// the network or the real objective backend.

sealed class StreamEvent {
  const StreamEvent();
}

/// A newly completed 10-second rate window (ECG HR + PPG pulse).
class RateWindowEvent extends StreamEvent {
  final RateWindow window;
  final List<Observation> observations;
  const RateWindowEvent(this.window, this.observations);
}

/// A newly completed minute summary.
class MinuteEvent extends StreamEvent {
  final MinuteRecord record;
  final List<Observation> observations;
  const MinuteEvent(this.record, this.observations);
}

/// Heartbeat: current course time (seconds from origin) and whether the
/// prepared stream has ended.
class ClockEvent extends StreamEvent {
  final double cursorSec;
  final bool ended;
  const ClockEvent(this.cursorSec, this.ended);
}

/// Everything already available at the cursor, for (re)hydration.
class StreamSnapshot {
  final List<MinuteRecord> minutes; // all completed minutes, chronological
  final List<RateWindow> recentRates; // latest completed 10-s windows (bounded)
  final double cursorSec;
  const StreamSnapshot(this.minutes, this.recentRates, this.cursorSec);
}

abstract class PatientStreamSource {
  PatientStreamFixture get fixture;
  Stream<StreamEvent> get events;
  double get cursorSec;
  double get speed;
  bool get running;
  bool get ended;

  Future<void> load();

  /// Rehydrates at [startMin] (default: the opening cursor) without starting.
  StreamSnapshot seek(int? startMin);
  void start();
  void suspend();
  void setSpeed(double speed);
  void dispose();
}

/// Monotonic time source (never affected by device wall-clock changes).
abstract class MonotonicClock {
  Duration get now;
}

class StopwatchClock implements MonotonicClock {
  final Stopwatch _sw = Stopwatch()..start();
  @override
  Duration get now => _sw.elapsed;
}

// ─── Local fixture transport ───────────────────────────────────────────────

class LocalFixtureStreamSource implements PatientStreamSource {
  static const assetPath = 'assets/demo/patient_stream.json';
  static const recentRateCapacity = 30; // 5 minutes of 10-s windows

  final MonotonicClock _clock;
  final Duration tickPeriod;
  final Future<String> Function() _loader;

  LocalFixtureStreamSource({
    MonotonicClock? clock,
    this.tickPeriod = const Duration(milliseconds: 250),
    Future<String> Function()? loader,
  })  : _clock = clock ?? StopwatchClock(),
        _loader = loader ?? (() => rootBundle.loadString(assetPath));

  PatientStreamFixture? _fx;
  @override
  PatientStreamFixture get fixture => _fx!;

  // Synchronous delivery: events are handed over inside tick(), so a seek or
  // reset can never be followed by stale queued events.
  final _ctrl = StreamController<StreamEvent>.broadcast(sync: true);
  @override
  Stream<StreamEvent> get events => _ctrl.stream;

  // cursorSec = min(endSec, anchorSec + (clock.now - anchorClock) * speed)
  double _anchorSec = 0;
  Duration _anchorClock = Duration.zero;
  double _speed = 1;
  bool _running = false;
  Timer? _timer;

  // Number of completed slots/minutes already published (exclusive bounds).
  int _publishedSlots = 0;
  int _publishedMinutes = 0;

  double get _endSec => fixture.endMin * 60.0;

  @override
  double get speed => _speed;
  @override
  bool get running => _running;
  @override
  bool get ended => cursorSec >= _endSec;

  @override
  double get cursorSec {
    if (!_running) return _anchorSec;
    final dt = (_clock.now - _anchorClock).inMicroseconds / 1e6;
    return math.min(_endSec, _anchorSec + dt * _speed);
  }

  @override
  Future<void> load() async {
    if (_fx != null) return;
    _fx = PatientStreamFixture.fromJson(
        jsonDecode(await _loader()) as Map<String, dynamic>);
    _anchorSec = fixture.openingMin * 60.0;
    _publishedSlots = fixture.openingMin * 6;
    _publishedMinutes = fixture.openingMin;
  }

  @override
  StreamSnapshot seek(int? startMin) {
    final wasRunning = _running;
    suspend();
    final m = (startMin ?? fixture.openingMin)
        .clamp(fixture.openingMin, fixture.endMin);
    _anchorSec = m * 60.0;
    _publishedSlots = m * 6;
    _publishedMinutes = m;

    final minutes = <MinuteRecord>[
      for (var i = 0; i < m; i++)
        ?fixture.minute(i),
    ];
    final rates = <RateWindow>[];
    for (var s = m * 6 - 1;
        s >= 0 && rates.length < recentRateCapacity;
        s--) {
      final w = fixture.rateWindow(s);
      if (w == null) break; // no 10-s history before this
      rates.add(w);
    }
    if (wasRunning) start();
    return StreamSnapshot(minutes, rates.reversed.toList(), _anchorSec);
  }

  @override
  void start() {
    if (_running || ended) return;
    _anchorClock = _clock.now;
    _running = true;
    _timer?.cancel();
    _timer = Timer.periodic(tickPeriod, (_) => tick());
  }

  /// Stops time progression, keeping the cursor where it is.
  @override
  void suspend() {
    if (!_running) return;
    tick(); // flush anything already due before freezing
    _anchorSec = cursorSec;
    _running = false;
    _timer?.cancel();
    _timer = null;
  }

  @override
  void setSpeed(double speed) {
    if (speed <= 0) return;
    if (_running) {
      _anchorSec = cursorSec;
      _anchorClock = _clock.now;
    }
    _speed = speed;
  }

  /// Publishes everything that has become due, in chronological order, once.
  /// Public so tests can drive it with a fake clock.
  void tick() {
    if (_fx == null || _ctrl.isClosed) return;
    final c = cursorSec;
    final dueSlots = (c / 10).floor();
    final dueMinutes = (c / 60).floor();
    final now = DateTime.now().toUtc();

    final pending = <(int endSec, int order, StreamEvent e)>[];
    for (var s = _publishedSlots; s < dueSlots; s++) {
      final w = fixture.rateWindow(s);
      if (w == null) continue;
      pending.add((w.endSec, 0, RateWindowEvent(w, fixture.rateObservations(w, now))));
    }
    for (var m = _publishedMinutes; m < dueMinutes; m++) {
      final r = fixture.minute(m);
      if (r == null) continue;
      pending.add(((m + 1) * 60, 1, MinuteEvent(r, fixture.minuteObservations(r, now))));
    }
    if (dueSlots > _publishedSlots) _publishedSlots = dueSlots;
    if (dueMinutes > _publishedMinutes) _publishedMinutes = dueMinutes;

    pending.sort((a, b) =>
        a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2));
    for (final p in pending) {
      _ctrl.add(p.$3);
    }

    final isEnded = c >= _endSec;
    _ctrl.add(ClockEvent(c, isEnded));
    if (isEnded && _running) {
      _anchorSec = _endSec;
      _running = false;
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ctrl.close();
  }
}
