/// A single accepted sensor packet envelope as received over the live WebSocket.
class ObjectivePacket {
  final String deviceId;
  final String bootId;
  final String sessionId;
  final int receivedAtMs;
  final String sequenceStatus; // first | normal | gap
  final int gapBefore;
  final String epochId;
  final double plotT0Ms;
  final RawSensorPacket raw;

  const ObjectivePacket({
    required this.deviceId,
    required this.bootId,
    required this.sessionId,
    required this.receivedAtMs,
    required this.sequenceStatus,
    required this.gapBefore,
    required this.epochId,
    required this.plotT0Ms,
    required this.raw,
  });

  bool get hasGap => gapBefore > 0 || sequenceStatus == 'gap';

  factory ObjectivePacket.fromJson(Map<String, dynamic> j) {
    return ObjectivePacket(
      deviceId: j['device_id'] as String? ?? '',
      bootId: j['boot_id'] as String? ?? '',
      sessionId: j['session_id'] as String? ?? '',
      receivedAtMs: j['received_at_ms'] as int? ?? 0,
      sequenceStatus: j['sequence_status'] as String? ?? 'normal',
      gapBefore: j['gap_before'] as int? ?? 0,
      epochId: j['epoch_id'] as String? ?? '',
      plotT0Ms: (j['plot_t0_ms'] as num?)?.toDouble() ?? 0.0,
      raw: RawSensorPacket.fromJson(
          j['raw_packet'] as Map<String, dynamic>? ?? {}),
    );
  }
}

class RawSensorPacket {
  final int seq;
  final int t0Us;
  final List<EcgSample> ecg;
  final List<PpgSample> ppg;
  final List<GsrSample> gsr;
  final List<ImuSample> imu;
  final List<TempSample> temp;

  const RawSensorPacket({
    required this.seq,
    required this.t0Us,
    required this.ecg,
    required this.ppg,
    required this.gsr,
    required this.imu,
    required this.temp,
  });

  factory RawSensorPacket.fromJson(Map<String, dynamic> j) {
    List<T> parse<T>(String key, T Function(List<dynamic>) fn) {
      final raw = j[key];
      if (raw is! List) return [];
      return raw.map((e) => fn(e as List<dynamic>)).toList();
    }

    return RawSensorPacket(
      seq: j['seq'] as int? ?? 0,
      t0Us: j['t0_us'] as int? ?? 0,
      ecg: parse('ecg', EcgSample.fromList),
      ppg: parse('ppg', PpgSample.fromList),
      gsr: parse('gsr', GsrSample.fromList),
      imu: parse('imu', ImuSample.fromList),
      temp: parse('temp', TempSample.fromList),
    );
  }
}

class EcgSample {
  final int dtUs;
  final int adc;
  final int loPlus;
  final int loMinus;

  const EcgSample(this.dtUs, this.adc, this.loPlus, this.loMinus);
  factory EcgSample.fromList(List<dynamic> l) =>
      EcgSample(l[0] as int, l[1] as int, l[2] as int, l[3] as int);

  bool get leadsOff => loPlus == 1 || loMinus == 1;
}

class PpgSample {
  final int dtUs;
  final int red;
  final int ir;

  const PpgSample(this.dtUs, this.red, this.ir);
  factory PpgSample.fromList(List<dynamic> l) =>
      PpgSample(l[0] as int, l[1] as int, l[2] as int);
}

class GsrSample {
  final int dtUs;
  final int raw;

  const GsrSample(this.dtUs, this.raw);
  factory GsrSample.fromList(List<dynamic> l) =>
      GsrSample(l[0] as int, l[1] as int);
}

class ImuSample {
  final int dtUs;
  final int ax, ay, az, gx, gy, gz;

  const ImuSample(this.dtUs, this.ax, this.ay, this.az, this.gx, this.gy, this.gz);
  factory ImuSample.fromList(List<dynamic> l) => ImuSample(
      l[0] as int, l[1] as int, l[2] as int, l[3] as int,
      l[4] as int, l[5] as int, l[6] as int);

  double get axG => ax / 16384.0;
  double get ayG => ay / 16384.0;
  double get azG => az / 16384.0;
  double get magnitude => _sqrt(axG * axG + ayG * ayG + azG * azG);

  static double _sqrt(double v) {
    if (v <= 0) return 0;
    double x = v;
    for (int i = 0; i < 10; i++) { x = (x + v / x) / 2; }
    return x;
  }
}

class TempSample {
  final int dtUs;
  final int raw;

  const TempSample(this.dtUs, this.raw);
  factory TempSample.fromList(List<dynamic> l) =>
      TempSample(l[0] as int, l[1] as int);

  double get celsius => raw * 0.0078125;
}

/// Summary of a persisted session's replay timeline
/// (`GET /api/objective/sessions/:id/replay`).
class ReplayManifest {
  final double durationMs;
  final int packetCount;
  final int ingestionGapEvents;
  final int ingestionMissingPackets;
  final int historyGapEvents;
  final int historyMissingPackets;
  final int bootCount;
  final int epochCount;
  final int? firstReceivedAtMs;
  final List<double> gapReplayMs;

  const ReplayManifest({
    required this.durationMs,
    required this.packetCount,
    required this.ingestionGapEvents,
    required this.ingestionMissingPackets,
    required this.historyGapEvents,
    required this.historyMissingPackets,
    required this.bootCount,
    required this.epochCount,
    required this.firstReceivedAtMs,
    required this.gapReplayMs,
  });

  factory ReplayManifest.fromJson(Map<String, dynamic> j) {
    int i(String k) => (j[k] as num?)?.toInt() ?? 0;
    return ReplayManifest(
      durationMs: (j['duration_ms'] as num?)?.toDouble() ?? 0,
      packetCount: i('packet_count'),
      ingestionGapEvents: i('ingestion_gap_events'),
      ingestionMissingPackets: i('ingestion_missing_packets'),
      historyGapEvents: i('history_gap_events'),
      historyMissingPackets: i('history_missing_packets'),
      bootCount: i('boot_count'),
      epochCount: i('epoch_count'),
      firstReceivedAtMs: (j['first_received_at_ms'] as num?)?.toInt(),
      gapReplayMs: (j['gaps'] as List<dynamic>? ?? [])
          .map((g) => ((g as Map<String, dynamic>)['replay_ms'] as num).toDouble())
          .toList(),
    );
  }
}

/// A stored packet positioned on the replay timeline
/// (`GET /api/objective/sessions/:id/replay/packets`).
class ReplayPacket {
  final String bootId;
  final String epochId;
  final int seq;
  final String sequenceStatus;
  final int gapBefore;
  final int historyGapBefore;
  final double replayT0Ms;
  final RawSensorPacket raw;

  const ReplayPacket({
    required this.bootId,
    required this.epochId,
    required this.seq,
    required this.sequenceStatus,
    required this.gapBefore,
    required this.historyGapBefore,
    required this.replayT0Ms,
    required this.raw,
  });

  /// Known-missing data (dropped in transit or in storage) precedes this packet.
  bool get hasGap => sequenceStatus == 'gap' || gapBefore > 0 || historyGapBefore > 0;

  factory ReplayPacket.fromJson(Map<String, dynamic> j) => ReplayPacket(
        bootId: j['boot_id'] as String? ?? '',
        epochId: j['epoch_id'] as String? ?? '',
        seq: (j['seq'] as num?)?.toInt() ?? 0,
        sequenceStatus: j['sequence_status'] as String? ?? 'normal',
        gapBefore: (j['gap_before'] as num?)?.toInt() ?? 0,
        historyGapBefore: (j['history_gap_before'] as num?)?.toInt() ?? 0,
        replayT0Ms: (j['replay_t0_ms'] as num?)?.toDouble() ?? 0,
        raw: RawSensorPacket.fromJson(j['raw_packet'] as Map<String, dynamic>? ?? {}),
      );
}
