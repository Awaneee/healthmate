/// Physiological feature-extraction results from the objective backend
/// (feat/objective-analysis): per-10 s window results and a final per-session
/// synthesis.

const analysisModalities = ['ecg', 'ppg', 'gsr', 'imu', 'temperature'];

/// Quality states ordered best → worst.
const analysisQualityStates = ['good', 'usable', 'limited', 'unavailable'];

class ModalityWindowResult {
  final String modality;
  final String quality; // good | usable | limited | unavailable
  final List<String> reasonCodes;
  final Map<String, dynamic> features;
  final List<String> observations;

  const ModalityWindowResult({
    required this.modality,
    required this.quality,
    required this.reasonCodes,
    required this.features,
    required this.observations,
  });

  double? value(String key) => (features[key] as num?)?.toDouble();

  factory ModalityWindowResult.fromJson(Map<String, dynamic> j) {
    final quality = j['quality'] as Map<String, dynamic>? ?? {};
    return ModalityWindowResult(
      modality: j['modality'] as String? ?? '',
      quality: quality['state'] as String? ?? 'unavailable',
      reasonCodes: (quality['reason_codes'] as List<dynamic>? ?? []).cast<String>(),
      features: j['features'] as Map<String, dynamic>? ?? {},
      observations: (j['observations'] as List<dynamic>? ?? []).cast<String>(),
    );
  }
}

class AnalysisWindowResult {
  final double replayStartMs;
  final double replayEndMs;
  final Map<String, ModalityWindowResult> modalities;
  final String pattern;
  final String evidenceTier; // corroborated | moderate | limited | insufficient
  final List<String> rulesTriggered;

  const AnalysisWindowResult({
    required this.replayStartMs,
    required this.replayEndMs,
    required this.modalities,
    required this.pattern,
    required this.evidenceTier,
    required this.rulesTriggered,
  });

  factory AnalysisWindowResult.fromJson(Map<String, dynamic> j) {
    final result = j['result'] as Map<String, dynamic>? ?? {};
    final raw = result['modality_results'] as Map<String, dynamic>? ?? {};
    final multimodal = result['multimodal_result'] as Map<String, dynamic>? ?? {};
    return AnalysisWindowResult(
      replayStartMs: (j['replay_start_ms'] as num?)?.toDouble() ?? 0,
      replayEndMs: (j['replay_end_ms'] as num?)?.toDouble() ?? 0,
      modalities: raw.map((k, v) => MapEntry(k, ModalityWindowResult.fromJson(v as Map<String, dynamic>))),
      pattern: multimodal['pattern'] as String? ?? '',
      evidenceTier: multimodal['evidence_tier'] as String? ?? 'insufficient',
      rulesTriggered: (result['rules_triggered'] as List<dynamic>? ?? []).cast<String>(),
    );
  }
}

class FeatureTrend {
  final double? median;
  final double? first;
  final double? last;
  final int validWindows;

  const FeatureTrend({this.median, this.first, this.last, required this.validWindows});

  factory FeatureTrend.fromJson(Map<String, dynamic> j) => FeatureTrend(
        median: (j['median'] as num?)?.toDouble(),
        first: (j['first_valid'] as num?)?.toDouble(),
        last: (j['last_valid'] as num?)?.toDouble(),
        validWindows: (j['valid_window_count'] as num?)?.toInt() ?? 0,
      );
}

class AnalysisPattern {
  final String label;
  final int count;
  final List<String> evidenceTiers;
  final List<String> supportingModalities;

  const AnalysisPattern({
    required this.label,
    required this.count,
    required this.evidenceTiers,
    required this.supportingModalities,
  });
}

class FinalSessionAnalysis {
  /// complete | pending | unavailable | error
  final String state;
  final int completedWindows;
  final double durationMs;
  final Map<String, Map<String, int>> qualityCounts; // modality -> state -> windows
  final Map<String, Map<String, FeatureTrend>> trends; // modality -> feature -> trend
  final List<AnalysisPattern> patterns;
  final Map<String, int> evidenceTierCounts;
  final List<String> baselineReadyModalities;

  const FinalSessionAnalysis({
    required this.state,
    required this.completedWindows,
    required this.durationMs,
    required this.qualityCounts,
    required this.trends,
    required this.patterns,
    required this.evidenceTierCounts,
    required this.baselineReadyModalities,
  });

  bool get available => state == 'complete';

  /// Most common quality state for a modality across completed windows.
  String dominantQuality(String modality) {
    final counts = qualityCounts[modality];
    if (counts == null || counts.isEmpty) return 'unavailable';
    return analysisQualityStates.reduce((a, b) => (counts[b] ?? 0) > (counts[a] ?? 0) ? b : a);
  }

  double? median(String modality, String feature) => trends[modality]?[feature]?.median;

  factory FinalSessionAnalysis.fromJson(Map<String, dynamic> j) {
    final finalAnalysis = j['final_analysis'] as Map<String, dynamic>? ?? {};
    final state = finalAnalysis['state'] as String? ?? 'unavailable';
    final r = finalAnalysis['result'] as Map<String, dynamic>?;
    if (r == null) {
      return FinalSessionAnalysis(
        state: state,
        completedWindows: 0,
        durationMs: 0,
        qualityCounts: const {},
        trends: const {},
        patterns: const [],
        evidenceTierCounts: const {},
        baselineReadyModalities: const [],
      );
    }
    final session = r['session'] as Map<String, dynamic>? ?? {};
    final quality = (r['quality'] as Map<String, dynamic>? ?? {})['modality_quality_states'] as Map<String, dynamic>? ?? {};
    final trends = r['feature_trends'] as Map<String, dynamic>? ?? {};
    final multimodal = r['multimodal_summary'] as Map<String, dynamic>? ?? {};
    final patterns = (multimodal['patterns'] as Map<String, dynamic>? ?? {}).entries.map((e) {
      final p = e.value as Map<String, dynamic>;
      return AnalysisPattern(
        label: e.key,
        count: (p['count'] as num?)?.toInt() ?? 0,
        evidenceTiers: (p['evidence_tiers'] as List<dynamic>? ?? []).cast<String>(),
        supportingModalities: (p['supporting_modalities'] as List<dynamic>? ?? []).cast<String>(),
      );
    }).toList()
      ..sort((a, b) => b.count.compareTo(a.count));

    return FinalSessionAnalysis(
      state: state,
      completedWindows: (session['completed_window_count'] as num?)?.toInt() ?? 0,
      durationMs: (session['duration_ms'] as num?)?.toDouble() ?? 0,
      qualityCounts: quality.map((m, v) => MapEntry(
            m,
            (v as Map<String, dynamic>).map((s, n) => MapEntry(s, (n as num).toInt())),
          )),
      trends: trends.map((m, v) => MapEntry(
            m,
            (v as Map<String, dynamic>).map((f, t) => MapEntry(f, FeatureTrend.fromJson(t as Map<String, dynamic>))),
          )),
      patterns: patterns,
      evidenceTierCounts: (multimodal['evidence_tier_counts'] as Map<String, dynamic>? ?? {})
          .map((k, v) => MapEntry(k, (v as num).toInt())),
      baselineReadyModalities:
          (((r['baseline'] as Map<String, dynamic>?)?['ready_modalities']) as List<dynamic>? ?? []).cast<String>(),
    );
  }
}

/// Plain-language explanations for the backend's quality reason codes.
String describeReasonCode(String code) {
  if (code.startsWith('LEAD_OFF')) return 'ECG electrodes not attached';
  return switch (code) {
    'NO_VALID_PULSES' => 'No pulse found — finger not on the sensor?',
    'PULSE_INTERVAL_INSUFFICIENT' => 'Too few pulses to measure rate',
    'RR_INSUFFICIENT' => 'Too few heartbeats to measure rate',
    'SATURATED' => 'Sensor reading maxed out — check skin contact',
    'HIGH_MOTION' => 'Too much movement for a clean reading',
    'LARGE_GAP' || 'PACKET_GAP' => 'Data dropped during this window',
    'COVERAGE_BELOW_50' || 'COVERAGE_BELOW_80' => 'Partial data in this window',
    'SAMPLES_BELOW_10' || 'SAMPLES_BELOW_16' => 'Too few samples',
    'NO_SAMPLES' => 'No samples received',
    'STALE' => 'Signal not changing',
    _ => code.toLowerCase().replaceAll('_', ' '),
  };
}
