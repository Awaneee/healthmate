import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../models/objective_analysis.dart';
import '../../shared/widgets/app_card.dart';

const _modalityLabels = {
  'ecg': 'Heart (ECG)',
  'ppg': 'Pulse (PPG)',
  'gsr': 'Skin response (GSR)',
  'imu': 'Movement',
  'temperature': 'Skin temperature',
};

const _modalityIcons = {
  'ecg': Icons.monitor_heart_rounded,
  'ppg': Icons.favorite_rounded,
  'gsr': Icons.water_drop_rounded,
  'imu': Icons.directions_walk_rounded,
  'temperature': Icons.thermostat_rounded,
};

Color qualityColor(String state) => switch (state) {
  'good' => AppTheme.success,
  'usable' => AppTheme.accent,
  'limited' => AppTheme.warning,
  _ => AppTheme.textSecondary,
};

Color evidenceColor(String tier) => switch (tier) {
  'corroborated' => AppTheme.error,
  'moderate' => Colors.orange,
  'limited' => AppTheme.warning,
  _ => AppTheme.textSecondary,
};

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

String? _fmt(double? v, String unit, {int digits = 0}) => v == null ? null : '${v.toStringAsFixed(digits)} $unit';

/// Headline value for one modality from a window's features.
String? windowHeadline(ModalityWindowResult r) => switch (r.modality) {
  'ecg' => _fmt(r.value('heart_rate_bpm'), 'bpm'),
  'ppg' => _fmt(r.value('pulse_rate_bpm'), 'bpm'),
  'gsr' => _fmt(r.value('gsr_raw_mean'), 'raw'),
  'imu' =>
    r.features['movement_level'] == null
        ? null
        : '${_cap(r.features['movement_level'] as String)} · ${r.value('motion_index_g')?.toStringAsFixed(3)} g',
  'temperature' => _fmt(r.value('temperature_mean_c'), '°C', digits: 1),
  _ => null,
};

/// Every feature the backend extracts per 10 s window (label, key, unit, decimals),
/// mirroring `src/objective/analysis/types.ts` in objective-monitoring-backend.
const windowFeatureSpecs = <String, List<(String, String, String, int)>>{
  'ecg': [
    ('Beats', 'beat_count', '', 0),
    ('Heart rate', 'heart_rate_bpm', 'bpm', 0),
    ('RR interval', 'rr_interval_ms', 'ms', 0),
    ('RR mean', 'rr_mean_ms', 'ms', 0),
    ('RR std (HRV)', 'rr_std_ms', 'ms', 1),
    ('ECG range', 'ecg_range_adc', 'adc', 0),
    ('Lead-off', 'lead_off_fraction', '%', 0),
  ],
  'ppg': [
    ('Pulses', 'pulse_count', '', 0),
    ('Pulse rate', 'pulse_rate_bpm', 'bpm', 0),
    ('Pulse interval', 'pulse_interval_ms', 'ms', 0),
    ('Interval mean', 'pulse_interval_mean_ms', 'ms', 0),
    ('Interval std', 'pulse_interval_std_ms', 'ms', 1),
    ('Amplitude', 'pulse_amplitude_raw', 'raw', 0),
    ('Red mean', 'ppg_red_mean', 'raw', 0),
    ('IR mean', 'ppg_ir_mean', 'raw', 0),
    ('Red std', 'ppg_red_std', 'raw', 1),
    ('IR std', 'ppg_ir_std', 'raw', 1),
  ],
  'gsr': [
    ('Mean', 'gsr_raw_mean', 'raw', 0),
    ('Min', 'gsr_raw_min', 'raw', 0),
    ('Max', 'gsr_raw_max', 'raw', 0),
    ('Range', 'gsr_raw_range', 'raw', 0),
    ('Std', 'gsr_raw_std', 'raw', 1),
    ('Δ baseline', 'gsr_raw_delta_from_baseline', 'raw', 0),
    ('Slope', 'gsr_raw_slope_raw_per_s', 'raw/s', 2),
    ('Robust z', 'gsr_robust_z', '', 2),
  ],
  'imu': [
    ('Accel mean', 'acceleration_magnitude_g_mean', 'g', 3),
    ('Accel std', 'acceleration_magnitude_g_std', 'g', 3),
    ('Motion index', 'motion_index_g', 'g', 3),
    ('Gyro mean', 'gyro_magnitude_dps_mean', '°/s', 1),
    ('Level', 'movement_level', '', 0),
  ],
  'temperature': [
    ('Mean', 'temperature_mean_c', '°C', 2),
    ('Min', 'temperature_min_c', '°C', 2),
    ('Max', 'temperature_max_c', '°C', 2),
    ('Δ in window', 'temperature_delta_c', '°C', 2),
    ('Slope', 'temperature_slope_c_per_min', '°C/min', 2),
  ],
};

String _featureValue(ModalityWindowResult r, String key, String unit, int digits) {
  final raw = r.features[key];
  if (raw == null) return '—';
  if (raw is String) return _cap(raw);
  var v = (raw as num).toDouble();
  if (unit == '%') v *= 100;
  final n = v.toStringAsFixed(digits);
  return unit.isEmpty
      ? n
      : unit == '%'
      ? '$n%'
      : '$n $unit';
}

class _QualityChip extends StatelessWidget {
  final String state;
  const _QualityChip(this.state);

  @override
  Widget build(BuildContext context) {
    final c = qualityColor(state);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
      child: Text(
        _cap(state),
        maxLines: 1,
        softWrap: false,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c),
      ),
    );
  }
}

/// Whole-session summary from `/final-analysis`.
class SessionAnalysisCard extends StatelessWidget {
  final FinalSessionAnalysis? analysis;
  final bool loading;
  const SessionAnalysisCard({super.key, required this.analysis, this.loading = false});

  @override
  Widget build(BuildContext context) {
    final a = analysis;
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.analytics_rounded, color: AppTheme.primary, size: 20),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Session analysis',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                    ),
                    Text(
                      'Features extracted from every 10-second window',
                      style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (a == null || !a.available)
            Text(switch (a?.state) {
              'pending' => 'Analysis is still being computed for this session.',
              'error' => 'Analysis failed for this session.',
              _ => 'No analysis is stored for this session.',
            }, style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary))
          else
            ..._buildBody(a),
        ],
      ),
    );
  }

  List<Widget> _buildBody(FinalSessionAnalysis a) {
    final metrics = <(String, String, String?)>[
      ('Heart rate', 'ecg', _fmt(a.median('ecg', 'heart_rate_bpm'), 'bpm')),
      ('Pulse rate', 'ppg', _fmt(a.median('ppg', 'pulse_rate_bpm'), 'bpm')),
      ('Skin temp', 'temperature', _fmt(a.median('temperature', 'temperature_mean_c'), '°C', digits: 1)),
      ('Motion', 'imu', _fmt(a.median('imu', 'motion_index_g'), 'g', digits: 3)),
    ];
    final tiers = a.evidenceTierCounts;
    final flagged = (tiers['corroborated'] ?? 0) + (tiers['moderate'] ?? 0) + (tiers['limited'] ?? 0);

    return [
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 2.4,
        children: [
          for (final (label, modality, value) in metrics)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(14)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
                  const SizedBox(height: 2),
                  Text(
                    value ?? 'Not measurable',
                    style: TextStyle(
                      fontSize: value == null ? 12 : 16,
                      fontWeight: FontWeight.w800,
                      color: value == null ? AppTheme.textSecondary : AppTheme.textPrimary,
                    ),
                  ),
                  if (value != null)
                    const Text('session median', style: TextStyle(fontSize: 9, color: AppTheme.textSecondary)),
                ],
              ),
            ),
        ],
      ),
      const SizedBox(height: 16),
      const Text(
        'Signal quality across windows',
        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
      ),
      const SizedBox(height: 8),
      for (final m in analysisModalities) _QualityBar(modality: m, counts: a.qualityCounts[m] ?? const {}),
      const SizedBox(height: 14),
      Row(
        children: [
          const Expanded(
            child: Text(
              'Findings',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
            ),
          ),
          Text(
            '$flagged of ${a.completedWindows} windows flagged',
            style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
          ),
        ],
      ),
      const SizedBox(height: 6),
      for (final p in a.patterns)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 5),
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: evidenceColor(p.evidenceTiers.isEmpty ? 'insufficient' : p.evidenceTiers.first),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(p.label, style: const TextStyle(fontSize: 12, color: AppTheme.textPrimary, height: 1.4)),
              ),
              Text(
                '${p.count}×',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.textSecondary),
              ),
            ],
          ),
        ),
      const SizedBox(height: 6),
      const Text(
        'Research prototype output from rule-based feature extraction. Not a diagnosis.',
        style: TextStyle(fontSize: 10, color: AppTheme.textSecondary, fontStyle: FontStyle.italic),
      ),
    ];
  }
}

class _QualityBar extends StatelessWidget {
  final String modality;
  final Map<String, int> counts;
  const _QualityBar({required this.modality, required this.counts});

  @override
  Widget build(BuildContext context) {
    final total = counts.values.fold<int>(0, (a, b) => a + b);
    final dominant = total == 0
        ? 'unavailable'
        : analysisQualityStates.reduce((a, b) => (counts[b] ?? 0) > (counts[a] ?? 0) ? b : a);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(_modalityIcons[modality], size: 16, color: AppTheme.textSecondary),
          const SizedBox(width: 6),
          SizedBox(
            width: 128,
            child: Text(
              _modalityLabels[modality]!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: AppTheme.textPrimary),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LayoutBuilder(
                builder: (_, c) => Container(
                  height: 8,
                  color: AppTheme.divider,
                  child: Row(
                    children: [
                      if (total > 0)
                        for (final s in analysisQualityStates)
                          if ((counts[s] ?? 0) > 0)
                            Container(
                              width: c.maxWidth * counts[s]! / total,
                              color: qualityColor(s).withValues(alpha: s == 'unavailable' ? 0.35 : 1),
                            ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 96,
            child: Align(alignment: Alignment.centerRight, child: _QualityChip(dominant)),
          ),
        ],
      ),
    );
  }
}

/// Feature readout for the 10 s analysis window under the replay cursor.
class WindowAnalysisCard extends StatelessWidget {
  final AnalysisWindowResult? window;
  final String rangeLabel;
  const WindowAnalysisCard({super.key, required this.window, required this.rangeLabel});

  @override
  Widget build(BuildContext context) {
    final w = window;
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.timer_outlined, size: 18, color: AppTheme.primary),
              const SizedBox(width: 6),
              Text(
                'This window · $rangeLabel',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'All features extracted from this 10 s window',
            style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 10),
          if (w == null)
            const Text(
              'No analysis for this part of the recording (partial window or data gap).',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            )
          else ...[
            for (final m in analysisModalities)
              if (w.modalities[m] != null) _WindowRow(result: w.modalities[m]!),
            const SizedBox(height: 4),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: evidenceColor(w.evidenceTier).withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.hub_rounded, size: 16, color: evidenceColor(w.evidenceTier)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      w.pattern,
                      style: const TextStyle(fontSize: 12, color: AppTheme.textPrimary, height: 1.35),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _cap(w.evidenceTier),
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: evidenceColor(w.evidenceTier)),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _WindowRow extends StatelessWidget {
  final ModalityWindowResult result;
  const _WindowRow({required this.result});

  @override
  Widget build(BuildContext context) {
    final headline = windowHeadline(result);
    final reasons = {for (final c in result.reasonCodes) describeReasonCode(c)}.toList();
    final specs = windowFeatureSpecs[result.modality] ?? const [];
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: qualityColor(result.quality).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(_modalityIcons[result.modality], size: 16, color: qualityColor(result.quality)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _modalityLabels[result.modality] ?? result.modality,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                    ),
                    if (reasons.isNotEmpty)
                      Text(
                        reasons.join(' · '),
                        style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary, height: 1.3),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    headline ?? '—',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: headline == null ? AppTheme.textSecondary : AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  _QualityChip(result.quality),
                ],
              ),
            ],
          ),
          if (specs.isNotEmpty) ...[
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (context, c) {
                final cell = (c.maxWidth - 6) / 2;
                return Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final (label, key, unit, digits) in specs)
                      Container(
                        width: cell,
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                        decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(8)),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 10.5, color: AppTheme.textSecondary),
                              ),
                            ),
                            Text(
                              _featureValue(result, key, unit, digits),
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
