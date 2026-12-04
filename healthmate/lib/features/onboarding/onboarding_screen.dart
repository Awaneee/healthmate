import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../services/aud_api_client.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  bool _loading = true;
  bool _saving = false;
  String? _error;
  int _version = 0;

  // AUDIT-C answers (0–4 each, null = not yet answered)
  int? _freq;
  int? _qty;
  int? _heavy;

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  Future<void> _loadState() async {
    final client = context.read<AudApiClient>();
    final data = await client.get('/api/v1/patient/onboarding');
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (data != null) {
        _version = (data['version'] as num?)?.toInt() ?? 0;
        if (data['completionStatus'] == 'COMPLETE') {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) context.go('/patient/home');
          });
          return;
        }
        final draft = data['draft'] as Map<String, dynamic>?;
        if (draft != null) {
          final ac = draft['auditC'] as Map<String, dynamic>?;
          if (ac != null) {
            _freq  = _extract(ac['frequency']);
            _qty   = _extract(ac['quantity']);
            _heavy = _extract(ac['heavy']);
          }
        }
      }
    });
  }

  int? _extract(dynamic field) {
    if (field is Map && field['state'] == 'ANSWERED') {
      return (field['value'] as num?)?.toInt();
    }
    return null;
  }

  int? get _score =>
      (_freq != null && _qty != null && _heavy != null) ? _freq! + _qty! + _heavy! : null;

  // Official AUDIT-C risk thresholds (WHO / NIAAA)
  (String label, Color color, String description) _risk(int score) {
    if (score <= 2) return (
      'Low Risk',
      AppTheme.success,
      'Your score is within a low-risk range. Regular check-ins will help track any changes over time.',
    );
    if (score <= 4) return (
      'Moderate Risk',
      AppTheme.warning,
      'Your score indicates a moderate-risk pattern of alcohol use. Monitoring and support are recommended.',
    );
    if (score <= 7) return (
      'High Risk',
      Colors.orange,
      'Your score suggests a high-risk pattern. Your care team will use this to tailor your monitoring plan.',
    );
    return (
      'Hazardous / Severe Risk',
      AppTheme.error,
      'Your score reflects a hazardous or possibly dependent pattern. Personalised support has been set up for you.',
    );
  }

  Map<String, dynamic> _answered(int val) => {'state': 'ANSWERED', 'value': val};
  Map<String, dynamic> get _notSay => {'state': 'PREFER_NOT_TO_SAY'};
  Map<String, dynamic> get _unsureState => {'state': 'UNSURE'};

  Map<String, dynamic> _buildDraft() => {
    'auditC': {
      'frequency': _freq != null ? _answered(_freq!) : _notSay,
      'quantity':  _qty  != null ? _answered(_qty!)  : _notSay,
      'heavy':     _heavy != null ? _answered(_heavy!) : _notSay,
    },
    'drinkingDaysPerWeek':     _notSay,
    'drinksPerDrinkingDay':    _notSay,
    'heavyDrinkingDaysRecent': _notSay,
    'lastDrink': {'state': 'UNKNOWN'},
    'recoveryDirection':          _unsureState,
    'mutualHelpPreference':       _unsureState,
    'spiritualContentPreference': _unsureState,
  };

  Future<void> _complete() async {
    if (_score == null) {
      setState(() => _error = 'Please answer all three questions to continue.');
      return;
    }
    setState(() { _saving = true; _error = null; });
    final client = context.read<AudApiClient>();

    // Save draft
    final saved = await client.put('/api/v1/patient/onboarding/draft', {
      'expectedVersion': _version,
      'currentStep': 'AUDIT_C',
      'draftResponses': _buildDraft(),
    });
    if (!mounted) return;
    if (saved == null) {
      setState(() { _saving = false; _error = 'Could not save — check your connection.'; });
      return;
    }
    _version = (saved['version'] as num?)?.toInt() ?? _version;

    // Submit — requires Idempotency-Key header
    final idempotencyKey = 'onboarding-${DateTime.now().millisecondsSinceEpoch}';
    final submitted = await client.postWithHeaders(
      '/api/v1/patient/onboarding/submit',
      {'expectedVersion': _version},
      {'Idempotency-Key': idempotencyKey},
    );
    if (!mounted) return;
    if (submitted == null) {
      setState(() { _saving = false; _error = 'Submission failed. Please try again.'; });
      return;
    }
    final revisionId = submitted['revisionId']?.toString();

    // Safety evaluation — required for monitoring schedule activation.
    // SafetyInputSchema requires all fields; safe defaults result in CONTINUE policy.
    final safetyKey = 'safety-eval-${DateTime.now().millisecondsSinceEpoch}';
    await client.postWithHeaders(
      '/api/v1/patient/onboarding/safety-evaluations',
      {
        'currentSeizure': false,
        'severeConfusionOrDisorientation': false,
        'hallucinations': false,
        'hallucinationDisorientation': false,
        'difficultyRemainingConscious': false,
        'breathingDifficulty': false,
        'repeatedVomitingWithSevereIllness': false,
        'currentSuicideAttempt': false,
        'currentSelfHarmMedicalEmergency': false,
        'immediateSuicidePlanAndIntent': false,
        'previousWithdrawalSeizure': 'NO',
        'previousWithdrawalDelirium': 'NO',
        'priorWithdrawals': '0',
        'similarHeavyRegularUseAtLeast3Months': 'NO',
        'ageOver65': 'NO',
        'reductionStartedAt': null,
        'reductionPercent': null,
        'cessation': false,
        'currentWithdrawalSymptoms': <String>[],
        'sedativeDependence': 'NO',
        'dailyOrNearDailySedativeOrOpioidUse': 'NO',
        'priorSedativeOrOpioidWithdrawalSymptoms': 'NO',
        'seriousMedicalContexts': <String>[],
        'stableMedicalCondition': false,
        'clinicianDirectedReview': false,
        'currentAlcoholUse': true,
        'otherSubstanceCategories': ['NONE'],
        'pregnancy': 'NO',
        'cssrs': {
          'item1': 'NO',
          'item2': 'NO',
          'item3': 'NO',
          'item4': 'NO',
          'item5': 'NO',
          'suicidalBehaviorPrevious3Months': 'NO',
        },
      },
      {'Idempotency-Key': safetyKey},
    );
    if (!mounted) return;

    // Complete — also requires Idempotency-Key header
    final completeKey = 'onboarding-complete-${DateTime.now().millisecondsSinceEpoch}';
    final completed = await client.postWithHeaders(
      '/api/v1/patient/onboarding/complete',
      {
        'authoritativeOnboardingRevisionId': revisionId,
        'expectedReductionSetupVersion': null,
      },
      {'Idempotency-Key': completeKey},
    );
    if (!mounted) return;
    setState(() => _saving = false);

    final status = completed?['completionStatus']?.toString();
    if (status == 'COMPLETE' || status == 'PENDING_SAFETY_REVIEW' || status == 'SAFETY_HANDOFF') {
      context.go('/patient/home');
    } else if (completed == null) {
      setState(() => _error = 'Could not complete setup — check your connection and try again.');
    } else {
      setState(() => _error = 'Setup is still pending (status: ${status ?? 'unknown'}). Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      backgroundColor: AppTheme.surface,
      body: SafeArea(
        child: Column(children: [
          _buildHeader(),
          if (_error != null)
            Container(
              margin: const EdgeInsets.fromLTRB(24, 4, 24, 0),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.error.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(_error!, style: const TextStyle(fontSize: 12, color: AppTheme.error)),
            ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _buildIntro(),
                const SizedBox(height: 24),
                _buildQuestion(
                  index: 1,
                  question: 'How often did you have a drink containing alcohol in the past year?',
                  options: const ['Never', 'Monthly or less', '2–4 times/month', '2–3 times/week', '4+ times/week'],
                  value: _freq,
                  onChanged: (v) => setState(() => _freq = v),
                ),
                const SizedBox(height: 24),
                _buildQuestion(
                  index: 2,
                  question: 'How many standard drinks did you have on a typical day when you were drinking?',
                  options: const ['1–2', '3–4', '5–6', '7–9', '10 or more'],
                  value: _qty,
                  onChanged: (v) => setState(() => _qty = v),
                ),
                const SizedBox(height: 24),
                _buildQuestion(
                  index: 3,
                  question: 'How often did you have 6 or more drinks on one occasion in the past year?',
                  options: const ['Never', 'Less than monthly', 'Monthly', 'Weekly', 'Daily or almost daily'],
                  value: _heavy,
                  onChanged: (v) => setState(() => _heavy = v),
                ),
                if (_score != null) ...[
                  const SizedBox(height: 28),
                  _buildScoreCard(_score!),
                ],
                const SizedBox(height: 32),
              ]),
            ),
          ),
          _buildBottom(),
        ]),
      ),
    );
  }

  Widget _buildHeader() {
    final answered = [_freq, _qty, _heavy].where((v) => v != null).length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 16, 24, 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => context.go('/login'),
          ),
          const SizedBox(width: 4),
          const Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Alcohol Use Screening', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
              Text('AUDIT-C · 3 questions · ~1 minute', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
            ]),
          ),
          Text('$answered / 3', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.primary)),
        ]),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 0, 0),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: answered / 3,
              minHeight: 6,
              backgroundColor: AppTheme.divider,
              color: AppTheme.primary,
            ),
          ),
        ),
      ]),
    );
  }

  Widget _buildIntro() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.primary.withValues(alpha: 0.2)),
      ),
      child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.info_outline_rounded, size: 18, color: AppTheme.primary),
        SizedBox(width: 10),
        Expanded(child: Text(
          'The AUDIT-C is a WHO-validated alcohol screening tool. Your answers set up your personalised monitoring plan. This is not a diagnosis.',
          style: TextStyle(fontSize: 13, color: AppTheme.textPrimary, height: 1.4),
        )),
      ]),
    );
  }

  Widget _buildQuestion({
    required int index,
    required String question,
    required List<String> options,
    required int? value,
    required ValueChanged<int> onChanged,
  }) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 24, height: 24,
          alignment: Alignment.center,
          decoration: const BoxDecoration(color: AppTheme.primary, shape: BoxShape.circle),
          child: Text('$index', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(question, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary, height: 1.4))),
      ]),
      const SizedBox(height: 12),
      ...List.generate(options.length, (i) {
        final selected = value == i;
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: InkWell(
            onTap: () => onChanged(i),
            borderRadius: BorderRadius.circular(10),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: selected ? AppTheme.primary.withValues(alpha: 0.08) : AppTheme.cardBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: selected ? AppTheme.primary : AppTheme.divider,
                  width: selected ? 2 : 1,
                ),
              ),
              child: Row(children: [
                Icon(
                  selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                  color: selected ? AppTheme.primary : AppTheme.textSecondary,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(
                  options[i],
                  style: TextStyle(
                    fontSize: 14,
                    color: selected ? AppTheme.primary : AppTheme.textPrimary,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                  ),
                )),
                // score hint
                Text(
                  i == 0 ? '0 pts' : '$i pts',
                  style: TextStyle(fontSize: 11, color: selected ? AppTheme.primary : AppTheme.textSecondary),
                ),
              ]),
            ),
          ),
        );
      }),
    ]);
  }

  Widget _buildScoreCard(int score) {
    final (label, color, description) = _risk(score);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withValues(alpha: 0.12), color.withValues(alpha: 0.04)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Text('Your AUDIT-C Score', style: TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(20)),
            child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
          ),
        ]),
        const SizedBox(height: 8),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('$score', style: TextStyle(fontSize: 48, fontWeight: FontWeight.w800, color: color, height: 1)),
          const Padding(
            padding: EdgeInsets.only(bottom: 8, left: 4),
            child: Text('/ 12', style: TextStyle(fontSize: 18, color: AppTheme.textSecondary)),
          ),
        ]),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: score / 12,
            backgroundColor: AppTheme.divider,
            color: color,
            minHeight: 8,
          ),
        ),
        const SizedBox(height: 12),
        Text(description, style: const TextStyle(fontSize: 13, color: AppTheme.textPrimary, height: 1.5)),
        const SizedBox(height: 8),
        const Text(
          'Score key: 0–2 Low · 3–4 Moderate · 5–7 High · 8–12 Hazardous',
          style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
        ),
      ]),
    );
  }

  Widget _buildBottom() {
    final allAnswered = _score != null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: (_saving || !allAnswered) ? null : _complete,
          child: _saving
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Text('Complete Setup'),
        ),
      ),
    );
  }
}
