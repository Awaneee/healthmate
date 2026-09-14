import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/aud_provider.dart';
import '../../../services/aud_api_client.dart';

enum _Step { alcoholUse, challenges, recoverySupport, review }

class AudCheckInFormScreen extends StatefulWidget {
  final Map<String, dynamic> checkInState;
  const AudCheckInFormScreen({super.key, required this.checkInState});

  @override
  State<AudCheckInFormScreen> createState() => _AudCheckInFormScreenState();
}

class _AudCheckInFormScreenState extends State<AudCheckInFormScreen> {
  _Step _step = _Step.alcoholUse;
  bool _saving = false;
  bool _submitting = false;
  String? _errorMsg;

  late final String _assessmentId;
  late int _draftVersion;
  late final List<Map<String, dynamic>> _items;

  // answer map: itemId -> dynamic (bool for BOOLEAN, int 0-7 for INTEGER_0_7)
  final Map<String, dynamic> _answers = {};

  String get _currentStepKey {
    switch (_step) {
      case _Step.alcoholUse:      return 'ALCOHOL_USE';
      case _Step.challenges:      return 'CHALLENGES';
      case _Step.recoverySupport: return 'RECOVERY_SUPPORT';
      case _Step.review:          return 'REVIEW';
    }
  }

  @override
  void initState() {
    super.initState();
    // assessment is nested under 'assessment'; instrument is at the top level of CheckInStateResponse
    final assessment = widget.checkInState['assessment'] as Map<String, dynamic>? ?? {};
    _assessmentId = assessment['assessmentId'] as String? ?? '';
    _draftVersion = assessment['draftVersion'] as int? ?? 0;

    final instrument = widget.checkInState['instrument'] as Map<String, dynamic>? ?? {};
    final rawItems = instrument['items'] as List<dynamic>? ?? [];
    _items = rawItems.map((e) => e as Map<String, dynamic>).toList();

    // Pre-fill from existing draft answers (field is 'answers', not 'draftAnswers')
    final draftAnswers = assessment['answers'] as Map<String, dynamic>? ?? {};
    for (final entry in draftAnswers.entries) {
      _answers[entry.key] = entry.value;
    }

    // Initialise defaults for unanswered items
    for (final item in _items) {
      final id = item['itemId'] as String? ?? '';
      if (!_answers.containsKey(id)) {
        final type = item['type'] as String? ?? 'INTEGER_0_7';
        _answers[id] = type == 'BOOLEAN' ? false : 0;
      }
    }
  }

  List<Map<String, dynamic>> get _stepItems {
    switch (_step) {
      case _Step.alcoholUse:
        return _items.where((i) => (i['itemId'] as String? ?? '').startsWith('U')).toList();
      case _Step.challenges:
        return _items.where((i) => (i['itemId'] as String? ?? '').startsWith('R')).toList();
      case _Step.recoverySupport:
        return _items.where((i) => (i['itemId'] as String? ?? '').startsWith('P')).toList();
      case _Step.review:
        return _items;
    }
  }

  String get _stepTitle {
    switch (_step) {
      case _Step.alcoholUse:      return 'Alcohol Use';
      case _Step.challenges:      return 'Challenges';
      case _Step.recoverySupport: return 'Recovery Support';
      case _Step.review:          return 'Review & Submit';
    }
  }

  int get _stepIndex => _Step.values.indexOf(_step);

  Future<void> _saveDraft() async {
    setState(() { _saving = true; _errorMsg = null; });
    final body = {
      'expectedDraftVersion': _draftVersion,
      'currentStep': _currentStepKey,
      'answers': _answers,
    };
    final result = await AudApiClient().put(
      '/api/v1/patient/assessments/$_assessmentId/draft',
      body,
    );
    if (result != null) {
      // Backend returns updated CheckInStateResponse; keep draftVersion in sync
      final updatedAssessment = result['assessment'] as Map<String, dynamic>?;
      if (updatedAssessment != null) {
        final newVersion = updatedAssessment['draftVersion'] as int?;
        if (newVersion != null) _draftVersion = newVersion;
      }
    }
    setState(() => _saving = false);
  }

  Future<void> _submit() async {
    setState(() { _submitting = true; _errorMsg = null; });
    final idempotencyKey = '$_assessmentId-${DateTime.now().millisecondsSinceEpoch}';
    final body = {
      'expectedDraftVersion': _draftVersion,
      'completionIntent': 'COMPLETE',
    };
    final result = await AudApiClient().postWithHeaders(
      '/api/v1/patient/assessments/$_assessmentId/submit',
      body,
      {'Idempotency-Key': idempotencyKey},
    );
    setState(() => _submitting = false);
    if (!mounted) return;
    if (result == null) {
      setState(() => _errorMsg = 'Submission failed. Please try again.');
      return;
    }
    await context.read<AudProvider>().loadHome();
    if (!mounted) return;
    context.pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Check-in submitted successfully!'), backgroundColor: AppTheme.success),
    );
  }

  void _next() async {
    if (_step == _Step.review) {
      await _submit();
    } else {
      // Save draft at every step so draftAnswerSnapshot stays in sync.
      // Submit reads answers from the DB snapshot, not the request body.
      await _saveDraft();
      if (!mounted) return;
      setState(() => _step = _Step.values[_stepIndex + 1]);
    }
  }

  void _back() {
    if (_step == _Step.alcoholUse) {
      context.pop();
    } else {
      setState(() => _step = _Step.values[_stepIndex - 1]);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        title: Text(_stepTitle),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: _back,
        ),
        actions: [
          if (_saving) const Padding(padding: EdgeInsets.all(16), child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))),
        ],
      ),
      body: Column(children: [
        _buildProgressBar(),
        if (_errorMsg != null)
          Container(
            width: double.infinity,
            color: AppTheme.error.withValues(alpha: 0.1),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Text(_errorMsg!, style: const TextStyle(color: AppTheme.error, fontSize: 13)),
          ),
        Expanded(
          child: _step == _Step.review ? _buildReview() : _buildItems(),
        ),
        _buildBottomBar(),
      ]),
    );
  }

  Widget _buildProgressBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(children: List.generate(_Step.values.length, (i) {
        final active = i == _stepIndex;
        final done = i < _stepIndex;
        return Expanded(child: Container(
          margin: EdgeInsets.only(right: i < _Step.values.length - 1 ? 4 : 0),
          height: 4,
          decoration: BoxDecoration(
            color: done ? AppTheme.success : active ? AppTheme.primary : AppTheme.divider,
            borderRadius: BorderRadius.circular(2),
          ),
        ));
      })),
    );
  }

  Widget _buildItems() {
    final items = _stepItems;
    if (items.isEmpty) {
      return const Center(child: Text('No questions for this section.', style: TextStyle(color: AppTheme.textSecondary)));
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 20),
      itemBuilder: (_, i) => _buildItem(items[i]),
    );
  }

  Widget _buildItem(Map<String, dynamic> item) {
    final id = item['itemId'] as String? ?? '';
    final prompt = item['prompt'] as String? ?? id;
    final type = item['type'] as String? ?? 'INTEGER_0_7';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(id, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.primary, letterSpacing: 1)),
        const SizedBox(height: 6),
        Text(prompt, style: const TextStyle(fontSize: 15, color: AppTheme.textPrimary, height: 1.4)),
        const SizedBox(height: 16),
        if (type == 'BOOLEAN') _buildBoolToggle(id, item) else _buildSlider(id, item),
      ]),
    );
  }

  Widget _buildBoolToggle(String id, Map<String, dynamic> item) {
    final val = _answers[id] as bool? ?? false;
    final responseLabels = item['responseLabels'] as Map<String, dynamic>?;
    final falseLabel = responseLabels?['false'] as String? ?? 'No';
    final trueLabel = responseLabels?['true'] as String? ?? 'Yes';
    return Row(children: [
      Expanded(child: GestureDetector(
        onTap: () => setState(() => _answers[id] = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: !val ? AppTheme.success.withValues(alpha: 0.15) : AppTheme.divider.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: !val ? AppTheme.success : Colors.transparent, width: 2),
          ),
          child: Center(child: Text(falseLabel, style: TextStyle(fontWeight: FontWeight.w600, color: !val ? AppTheme.success : AppTheme.textSecondary))),
        ),
      )),
      const SizedBox(width: 12),
      Expanded(child: GestureDetector(
        onTap: () => setState(() => _answers[id] = true),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: val ? AppTheme.error.withValues(alpha: 0.15) : AppTheme.divider.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: val ? AppTheme.error : Colors.transparent, width: 2),
          ),
          child: Center(child: Text(trueLabel, style: TextStyle(fontWeight: FontWeight.w600, color: val ? AppTheme.error : AppTheme.textSecondary))),
        ),
      )),
    ]);
  }

  Widget _buildSlider(String id, Map<String, dynamic> item) {
    final val = (_answers[id] as num?)?.toDouble() ?? 0;
    const double min = 0;
    const double max = 7;
    // Backend uses 'zero' and 'seven' as anchor keys, not 'left'/'right'
    final anchors = item['anchors'] as Map<String, dynamic>?;
    final leftLabel = anchors?['zero'] as String? ?? 'Not at all';
    final rightLabel = anchors?['seven'] as String? ?? 'Every day';
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(leftLabel, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(color: AppTheme.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
          child: Text('${val.toInt()}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.primary)),
        ),
        Text(rightLabel, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
      ]),
      SliderTheme(
        data: SliderTheme.of(context).copyWith(
          trackHeight: 6,
          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 12),
          overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
          activeTrackColor: AppTheme.primary,
          inactiveTrackColor: AppTheme.divider,
          thumbColor: AppTheme.primary,
          overlayColor: AppTheme.primary.withValues(alpha: 0.15),
        ),
        child: Slider(
          value: val,
          min: min,
          max: max,
          divisions: (max - min).toInt(),
          onChanged: (v) => setState(() => _answers[id] = v.toInt()),
        ),
      ),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: List.generate((max - min).toInt() + 1, (i) {
        final n = i + min.toInt();
        return Text('$n', style: TextStyle(fontSize: 10, color: n == val.toInt() ? AppTheme.primary : AppTheme.textSecondary, fontWeight: n == val.toInt() ? FontWeight.w700 : FontWeight.normal));
      })),
    ]);
  }

  Widget _buildReview() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      children: [
        const Text(
          'Please review your answers before submitting.',
          style: TextStyle(fontSize: 14, color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 16),
        ..._items.map((item) {
          final id = item['itemId'] as String? ?? '';
          final prompt = item['prompt'] as String? ?? id;
          final type = item['type'] as String? ?? 'INTEGER_0_7';
          final val = _answers[id];
          String display;
          if (type == 'BOOLEAN') {
            display = (val as bool? ?? false) ? 'Yes' : 'No';
          } else {
            display = '${(val as num?)?.toInt() ?? 0} / 7';
          }
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(color: AppTheme.cardBg, borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(id, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppTheme.primary, letterSpacing: 0.8)),
                const SizedBox(height: 2),
                Text(prompt, style: const TextStyle(fontSize: 13, color: AppTheme.textPrimary)),
              ])),
              const SizedBox(width: 12),
              Text(display, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
            ]),
          );
        }),
      ],
    );
  }

  Widget _buildBottomBar() {
    final isLast = _step == _Step.review;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, -4))],
      ),
      child: Row(children: [
        if (_step != _Step.alcoholUse)
          OutlinedButton(
            onPressed: (_saving || _submitting) ? null : _back,
            style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14)),
            child: const Text('Back'),
          ),
        if (_step != _Step.alcoholUse) const SizedBox(width: 12),
        Expanded(child: ElevatedButton(
          onPressed: (_saving || _submitting) ? null : _next,
          style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
          child: _submitting
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : Text(isLast ? 'Submit Check-in' : 'Next'),
        )),
      ]),
    );
  }
}
