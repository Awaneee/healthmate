// Runtime behaviour of the patient fixture stream, driven by a fake
// monotonic clock (real Timer ticks are replaced by explicit tick() calls).
//
//   flutter test test/patient_stream_test.dart

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:healthmate/models/patient_observation.dart';
import 'package:healthmate/providers/patient_stream_provider.dart';
import 'package:healthmate/services/patient_stream/patient_stream_source.dart';

class FakeClock implements MonotonicClock {
  Duration t = Duration.zero;
  @override
  Duration get now => t;
  void advance(double seconds) =>
      t += Duration(microseconds: (seconds * 1e6).round());
}

final _json = File('assets/demo/patient_stream.json').readAsStringSync();

({FakeClock clock, LocalFixtureStreamSource src, PatientStreamProvider p})
    _make({double speed = 1, int? start}) {
  final clock = FakeClock();
  final src = LocalFixtureStreamSource(
    clock: clock,
    tickPeriod: const Duration(days: 1), // ticks driven manually
    loader: () async => _json,
  );
  final p = PatientStreamProvider(src, initialSpeed: speed, initialStartMin: start);
  return (clock: clock, src: src, p: p);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('opening state is m4319, no future data', () async {
    final h = _make();
    await h.p.ensureStarted();
    expect(h.p.cursorSec, 4320 * 60);
    expect(h.p.minutes.last.m, 4319);
    expect(h.p.minutes.length, 4320);
    expect(h.p.latest[Metric.ecgHr]!.value, 74.869);
    expect(h.p.latest[Metric.ppgPulse]!.value, 74.168);
    expect(h.p.latest[Metric.eda]!.value, 3.425);
    expect(h.p.latest[Metric.wristMovement]!.value, 0.030);
    expect(h.p.latest[Metric.chestMovement]!.value, 0.021);
    expect(h.p.latest[Metric.skinTemp]!.value, 32.156);
    expect(h.p.recentRates.length, 6); // m4319's six 10-s windows
    expect(h.p.recentRates.last.endSec, 4320 * 60);
    // Event time is the fixture's, displayed in IST.
    final end = h.p.latest[Metric.ecgHr]!.eventEnd;
    expect(toIst(end).toIso8601String(), startsWith('2026-12-03T08:00:00'));
  });

  test('10-s and minute boundaries at 1x', () async {
    final h = _make();
    await h.p.ensureStarted();
    final c = h.clock, s = h.src, p = h.p;

    c.advance(9.9);
    s.tick();
    expect(p.rateEventsReceived, 0, reason: 'slot not complete yet');

    c.advance(0.1); // +10 s
    s.tick();
    expect(p.rateEventsReceived, 1);
    expect(p.latest[Metric.ecgHr10]!.value, 74.0);
    expect(p.minutes.last.m, 4319, reason: 'minute not complete yet');

    c.advance(10); // +20 s
    s.tick();
    expect(p.latest[Metric.ecgHr10]!.value, 74.6);
    expect(p.recentRates.last.endSec, 4320 * 60 + 20);

    c.advance(39.9); // +59.9 s
    s.tick();
    expect(p.minuteEventsReceived, 0);
    expect(p.rateEventsReceived, 5);

    c.advance(0.1); // +60 s
    s.tick();
    expect(p.minuteEventsReceived, 1);
    expect(p.rateEventsReceived, 6);
    expect(p.minutes.last.m, 4320);
    expect(p.latest[Metric.ecgHr]!.value, 74.4);
    // Skin/motion only change at the minute boundary, with minute event time.
    final skin = p.latest[Metric.skinTemp]!;
    expect(skin.value, 32.154);
    expect(skin.eventEnd.difference(skin.eventStart), const Duration(minutes: 1));
    expect(skin.subject, 'P014');
    expect(skin.unit, '°C');
    expect(skin.source, ObsSource.wrist);
    expect(skin.status, ObsStatus.accepted);
  });

  test('delayed tick catches up in order, once', () async {
    final h = _make();
    await h.p.ensureStarted();
    final order = <String>[];
    h.src.events.listen((e) {
      if (e is RateWindowEvent) order.add('r${e.window.slot}');
      if (e is MinuteEvent) order.add('m${e.record.m}');
    });
    h.clock.advance(130);
    h.src.tick();
    h.src.tick(); // repeated tick must not re-emit
    final base = 4320 * 6;
    expect(order, [
      for (var i = 0; i < 6; i++) 'r${base + i}',
      'm4320',
      for (var i = 6; i < 12; i++) 'r${base + i}',
      'm4321',
      'r${base + 12}',
    ]);
    expect(h.p.rateEventsReceived, 13);
    expect(h.p.minuteEventsReceived, 2);
    expect(h.p.recentRates.length, 19);
  });

  test('live buffer bounded to 30 windows; 6x speed; finite end', () async {
    final h = _make(speed: 6);
    await h.p.ensureStarted();
    for (var i = 0; i < 100; i++) {
      h.clock.advance(5); // 30 course seconds per step
      h.src.tick();
    }
    expect(h.p.ended, isTrue);
    expect(h.p.cursorSec, 4365 * 60);
    expect(h.p.minutes.last.m, 4364);
    expect(h.p.recentRates.length, 30);
    expect(h.src.running, isFalse);
    final before = h.p.rateEventsReceived;
    h.clock.advance(1000);
    h.src.tick();
    expect(h.p.rateEventsReceived, before, reason: 'no wraparound');
    expect(h.p.minutes.last.m, 4364);
  });

  test('82 -> 84 -> 78.958 progression from presenter start at m4333', () async {
    final h = _make(speed: 6, start: 4333);
    await h.p.ensureStarted();
    expect(h.p.minutes.last.m, 4332);
    expect(h.p.recentRates.length, 30);
    final seen = <double>[];
    for (var i = 0; i < 60; i++) {
      h.clock.advance(1);
      h.src.tick();
      final v = h.p.latest[Metric.ecgHr]!.value!;
      if (seen.isEmpty || seen.last != v) seen.add(v);
    }
    final i82 = seen.indexOf(82);
    expect(i82, greaterThan(0));
    expect(seen.sublist(i82 - 2, i82 + 3), [77.112, 78.328, 82, 84, 78.958]);
  });

  test('suspend/resume keeps cursor; reset rehydrates; no duplicates', () async {
    final h = _make();
    await h.p.ensureStarted();
    h.clock.advance(25);
    h.src.tick();
    h.p.setPresenterPaused(true);
    final frozen = h.p.cursorSec;
    h.clock.advance(300); // time passes while suspended
    h.src.tick();
    expect(h.p.cursorSec, frozen);
    h.p.setPresenterPaused(false);
    h.clock.advance(10);
    h.src.tick();
    expect(h.p.cursorSec, closeTo(frozen + 10, 1e-6));
    expect(h.p.rateEventsReceived, 3);
    final slots = h.p.recentRates.map((w) => w.slot).toList();
    expect(slots.toSet().length, slots.length);

    h.p.reset();
    expect(h.p.cursorSec, 4320 * 60);
    expect(h.p.minutes.last.m, 4319);
    expect(h.p.recentRates.length, 6);
    h.clock.advance(10);
    h.src.tick();
    expect(h.p.latest[Metric.ecgHr10]!.value, 74.0);
  });

  test('history gaps stay null; HR kept when wrist unavailable', () async {
    final h = _make();
    await h.p.ensureStarted();
    final m = h.p.minutes;
    for (final i in [600, 601]) {
      expect(m[i].hr, isNull);
      expect(m[i].chestMovement, isNull);
      expect(m[i].statusOf(Metric.ecgHr), ObsStatus.notRecorded);
      expect(m[i].pulse, isNotNull);
    }
    expect(m[602].hr, 87.408);
    for (final i in [3005, 3006]) {
      expect(m[i].pulse, isNull);
      expect(m[i].wristMovement, isNull);
      expect(m[i].statusOf(Metric.ppgPulse), ObsStatus.pendingDelivery);
      expect(m[i].hr, isNotNull, reason: 'chest HR not masked by wrist access');
    }
    expect(m[3007].pulse, 96.783);

    // 1-h trend over a gap window contains null (gap), not 0/interpolated.
    final day = h.p.trend(TrendRange.course, TrendMetric.heartRate);
    expect(day.values[Metric.ecgHr]!.every((v) => v == null || v > 0), isTrue);
    final cov = h.p.coverage(600, 602);
    expect(cov.chestRecorded, 0);
    expect(cov.wristRecorded, 1);
  });
}
