// Patient-facing observation model for the companion "Today / Trends" views.
//
// These are prepared, accepted descriptive measurements (minute summaries and
// 10-second rate estimates) — not raw sensor samples. Values are kept at full
// precision; rounding happens only at display time. A null value means the
// measurement is unavailable for that interval and must stay a gap.

/// Indian Standard Time offset used for display (the fixture's time zone,
/// Asia/Kolkata, has no DST). All computation uses UTC instants.
const istOffset = Duration(hours: 5, minutes: 30);

DateTime toIst(DateTime utc) => utc.toUtc().add(istOffset);

enum ObsSource { chest, wrist }

enum Metric {
  ecgHr10('ECG heart rate (10-s)', 'bpm', ObsSource.chest),
  ppgPulse10('PPG pulse rate (10-s)', 'bpm', ObsSource.wrist),
  ecgHr('ECG heart rate', 'bpm', ObsSource.chest),
  ppgPulse('PPG pulse rate', 'bpm', ObsSource.wrist),
  eda('Skin conductance (DC)', 'µS', ObsSource.wrist),
  chestMovement('Chest movement', 'g', ObsSource.chest),
  wristMovement('Wrist movement', 'g', ObsSource.wrist),
  skinTemp('Local skin-surface temperature', '°C', ObsSource.wrist);

  final String label;
  final String unit;
  final ObsSource source;
  const Metric(this.label, this.unit, this.source);
}

/// Why a value is or is not shown.
enum ObsStatus {
  accepted('Accepted'),
  notRecorded('Not recorded'),
  pendingDelivery('Recorded · awaiting delivery'),
  notQualified('Not available');

  final String label;
  const ObsStatus(this.label);
}

/// One timestamped measurement as delivered to the patient UI.
class Observation {
  final String subject;
  final Metric metric;
  final double? value;
  final DateTime eventStart; // UTC, inclusive
  final DateTime eventEnd; // UTC, exclusive
  final DateTime asOf; // course time at which it became available (UTC)
  final DateTime receivedAt; // device wall clock when the app received it
  final ObsStatus status;

  const Observation({
    required this.subject,
    required this.metric,
    required this.value,
    required this.eventStart,
    required this.eventEnd,
    required this.asOf,
    required this.receivedAt,
    required this.status,
  });

  String get unit => metric.unit;
  ObsSource get source => metric.source;
  bool get isAvailable => value != null && status == ObsStatus.accepted;
}

/// One complete minute `[m, m+1)` from the monitoring origin.
class MinuteRecord {
  final int m;
  final double? hr;
  final double? pulse;
  final double? eda;
  final double? chestMovement;
  final double? wristMovement;
  final double? skinTemp;
  final int chestRecordedS;
  final int wristRecordedS;
  final int chestAccessS;
  final int wristAccessS;

  const MinuteRecord({
    required this.m,
    this.hr,
    this.pulse,
    this.eda,
    this.chestMovement,
    this.wristMovement,
    this.skinTemp,
    required this.chestRecordedS,
    required this.wristRecordedS,
    required this.chestAccessS,
    required this.wristAccessS,
  });

  /// Parses a row using the fixture's `columns` index.
  factory MinuteRecord.fromRow(List<dynamic> row, Map<String, int> col) {
    double? d(String k) => (row[col[k]!] as num?)?.toDouble();
    int i(String k) => (row[col[k]!] as num? ?? 0).toInt();
    return MinuteRecord(
      m: i('m'),
      hr: d('hr_bpm'),
      pulse: d('pulse_bpm'),
      eda: d('eda_us'),
      chestMovement: d('chest_movement_g'),
      wristMovement: d('wrist_movement_g'),
      skinTemp: d('skin_c'),
      chestRecordedS: i('chest_recorded_s'),
      wristRecordedS: i('wrist_recorded_s'),
      chestAccessS: i('chest_access_s'),
      wristAccessS: i('wrist_access_s'),
    );
  }

  double? valueOf(Metric metric) => switch (metric) {
        Metric.ecgHr => hr,
        Metric.ppgPulse => pulse,
        Metric.eda => eda,
        Metric.chestMovement => chestMovement,
        Metric.wristMovement => wristMovement,
        Metric.skinTemp => skinTemp,
        _ => null,
      };

  /// Status derived from recorded vs. accessible seconds for that source.
  ObsStatus statusOf(Metric metric) {
    if (valueOf(metric) != null) return ObsStatus.accepted;
    final rec = metric.source == ObsSource.chest ? chestRecordedS : wristRecordedS;
    final acc = metric.source == ObsSource.chest ? chestAccessS : wristAccessS;
    if (rec == 0) return ObsStatus.notRecorded;
    if (acc < rec) return ObsStatus.pendingDelivery;
    return ObsStatus.notQualified;
  }

  static const minuteMetrics = [
    Metric.ecgHr,
    Metric.ppgPulse,
    Metric.eda,
    Metric.chestMovement,
    Metric.wristMovement,
    Metric.skinTemp,
  ];
}

/// One 10-second rate window. [slot] is the global slot index: it covers
/// course seconds `[slot*10, slot*10+10)`.
class RateWindow {
  final int slot;
  final double? ecgHr;
  final double? ppgPulse;
  const RateWindow(this.slot, this.ecgHr, this.ppgPulse);

  int get startSec => slot * 10;
  int get endSec => slot * 10 + 10;
}

class AssessmentSummary {
  final String id;
  final int recordingStartMin;
  final int recordingEndMin;
  final String condition;
  final String adherence;
  final int availableAtMin;
  final double? ecgHrMedianBpm;

  const AssessmentSummary({
    required this.id,
    required this.recordingStartMin,
    required this.recordingEndMin,
    required this.condition,
    required this.adherence,
    required this.availableAtMin,
    required this.ecgHrMedianBpm,
  });
}

class TailRow {
  final MinuteRecord minute;
  final List<double?> hr10;
  final List<double?> pulse10;
  const TailRow(this.minute, this.hr10, this.pulse10);
}

/// Parsed `patient_stream.json` (schema patient-stream-v1).
class PatientStreamFixture {
  final String patientId;
  final String patientDisplay;
  final String description;
  final DateTime originUtc;
  final int openingMin;
  final int endMin;
  final List<MinuteRecord> history;
  final Map<int, TailRow> tail; // keyed by minute
  final List<double?> openingRecentHr10;
  final List<double?> openingRecentPulse10;
  final Map<String, String> openingDevices;
  final List<AssessmentSummary> assessments;

  PatientStreamFixture._({
    required this.patientId,
    required this.patientDisplay,
    required this.description,
    required this.originUtc,
    required this.openingMin,
    required this.endMin,
    required this.history,
    required this.tail,
    required this.openingRecentHr10,
    required this.openingRecentPulse10,
    required this.openingDevices,
    required this.assessments,
  });

  factory PatientStreamFixture.fromJson(Map<String, dynamic> j) {
    if (j['schema'] != 'patient-stream-v1') {
      throw FormatException('Unsupported patient stream schema: ${j['schema']}');
    }
    final cols = (j['columns'] as List).cast<String>();
    final col = {for (var i = 0; i < cols.length; i++) cols[i]: i};
    List<double?> dl(dynamic v) =>
        (v as List).map((e) => (e as num?)?.toDouble()).toList(growable: false);

    final history = (j['history'] as List)
        .map((r) => MinuteRecord.fromRow(r as List, col))
        .toList(growable: false);
    final tail = <int, TailRow>{};
    for (final t in (j['live_tail'] as List).cast<Map<String, dynamic>>()) {
      final mr = MinuteRecord.fromRow(t['minute'] as List, col);
      tail[mr.m] = TailRow(mr, dl(t['hr10_bpm']), dl(t['pulse10_bpm']));
    }
    final time = j['time'] as Map<String, dynamic>;
    final patient = j['patient'] as Map<String, dynamic>;
    return PatientStreamFixture._(
      patientId: patient['id'] as String,
      patientDisplay: patient['display'] as String,
      description: j['description'] as String? ?? '',
      originUtc: DateTime.parse(time['origin'] as String).toUtc(),
      openingMin: time['opening_cursor_min'] as int,
      endMin: time['end_cursor_min'] as int,
      history: history,
      tail: tail,
      openingRecentHr10: dl(j['opening_recent_hr10_bpm']),
      openingRecentPulse10: dl(j['opening_recent_pulse10_bpm']),
      openingDevices: (j['opening_devices'] as Map).cast<String, String>(),
      assessments: (j['assessments'] as List).cast<Map<String, dynamic>>().map((a) {
        final rec = (a['recording'] as List).cast<num>();
        return AssessmentSummary(
          id: a['id'] as String,
          recordingStartMin: rec[0].toInt(),
          recordingEndMin: rec[1].toInt(),
          condition: a['condition'] as String,
          adherence: a['adherence'] as String,
          availableAtMin: (a['available_at'] as num).toInt(),
          ecgHrMedianBpm: (a['ecg_hr_median_bpm'] as num?)?.toDouble(),
        );
      }).toList(growable: false),
    );
  }

  DateTime atSec(num courseSec) =>
      originUtc.add(Duration(microseconds: (courseSec * 1e6).round()));

  /// Completed minute record for [m] (history or tail), or null if none.
  MinuteRecord? minute(int m) =>
      m >= 0 && m < history.length ? history[m] : tail[m]?.minute;

  /// 10-s rate window for a global slot, or null if no data for that slot.
  RateWindow? rateWindow(int slot) {
    final m = slot ~/ 6, j = slot % 6;
    final t = tail[m];
    if (t != null) return RateWindow(slot, t.hr10[j], t.pulse10[j]);
    if (m == openingMin - 1 && openingRecentHr10.length == 6) {
      return RateWindow(slot, openingRecentHr10[j], openingRecentPulse10[j]);
    }
    return null;
  }

  List<Observation> rateObservations(RateWindow w, DateTime receivedAt) {
    final start = atSec(w.startSec), end = atSec(w.endSec);
    Observation o(Metric metric, double? v) => Observation(
          subject: patientId,
          metric: metric,
          value: v,
          eventStart: start,
          eventEnd: end,
          asOf: end,
          receivedAt: receivedAt,
          status: v == null ? ObsStatus.notQualified : ObsStatus.accepted,
        );
    return [o(Metric.ecgHr10, w.ecgHr), o(Metric.ppgPulse10, w.ppgPulse)];
  }

  List<Observation> minuteObservations(MinuteRecord r, DateTime receivedAt) {
    final start = atSec(r.m * 60), end = atSec(r.m * 60 + 60);
    return [
      for (final metric in MinuteRecord.minuteMetrics)
        Observation(
          subject: patientId,
          metric: metric,
          value: r.valueOf(metric),
          eventStart: start,
          eventEnd: end,
          asOf: end,
          receivedAt: receivedAt,
          status: r.statusOf(metric),
        ),
    ];
  }
}
