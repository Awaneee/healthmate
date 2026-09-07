import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../services/aud_api_client.dart';

// ── Step indices ──────────────────────────────────────────────────────────────
const _kStepAuditC = 0;
const _kStepDrinking = 1;
const _kStepRecovery = 2;
const _kStepPreferences = 3;
const _kStepSafety = 4;
const _kTotalSteps = 5;

// ── Helpers ───────────────────────────────────────────────────────────────────
Map<String, dynamic> _answered(dynamic value) => {'state': 'ANSWERED', 'value': value};
Map<String, dynamic> _notAnswered() => {'state': 'NOT_YET_ANSWERED'};
Map<String, dynamic> _preferNotToSay() => {'state': 'PREFER_NOT_TO_SAY'};

String _stepName(int step) => const [
  'AUDIT_C', 'DRINKING_CONTEXT', 'RECOVERY_DIRECTION', 'PREFERENCES', 'SAFETY'
][step];

// ── Screen ────────────────────────────────────────────────────────────────────
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageController = PageController();
  int _step = 0;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  // Onboarding state from server
  int _version = 0;

  // AUDIT-C (0-4 each, or null = not answered)
  int? _auditFreq;
  int? _auditQty;
  int? _auditHeavy;
  bool _auditMissing = false; // "prefer not to say" the whole section

  // Drinking context
  int? _drinkDaysPerWeek;
  double? _drinksPerDay;
  int? _heavyDaysRecent;
  String _lastDrinkState = 'UNKNOWN'; // KNOWN|APPROXIMATE|UNKNOWN|PREFER_NOT_TO_SAY
  String? _lastDrinkDate;

  // Recovery direction
  String? _recoveryDirection; // ABSTINENCE|REDUCTION|UNSURE

  // Preferences
  String _mutualHelp = 'UNSURE';
  String _spiritual = 'UNSURE';

  // Safety
  final Map<String, bool> _safeBools = {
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
    'cessation': false,
    'currentAlcoholUse': true,
    'stableMedicalCondition': false,
    'clinicianDirectedReview': false,
  };
  String _priorWithdrawals = '0';
  String _prevSeizure = 'NO';
  String _prevDelirium = 'NO';
  String _similarHeavy = 'NO';
  String _sedativeDep = 'NO';
  String _dailySedative = 'NO';
  String _priorSedativeWd = 'NO';
  String _ageOver65 = 'NO';
  String _pregnancy = 'NO';
  List<String> _otherSubstances = ['NONE'];
  List<String> _withdrawalSymptoms = [];
  // C-SSRS
  final Map<String, String> _cssrs = {
    'item1': 'NO', 'item2': 'NO', 'item3': 'NO',
    'item4': 'NO', 'item5': 'NO', 'suicidalBehaviorPrevious3Months': 'NO',
  };

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  // ── Load existing onboarding state ─────────────────────────────────────────
  Future<void> _loadState() async {
    final client = context.read<AudApiClient>();
    final data = await client.get('/api/v1/patient/onboarding');
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (data != null) {
        _version = (data['version'] as num?)?.toInt() ?? 0;
        final draft = data['draft'] as Map<String, dynamic>?;
        if (draft != null) _applyDraft(draft);
        // If already complete, skip straight to home
        if (data['completionStatus'] == 'COMPLETE') {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) context.go('/patient/home');
          });
        }
      }
    });
  }

  void _applyDraft(Map<String, dynamic> draft) {
    final auditC = draft['auditC'] as Map<String, dynamic>?;
    if (auditC != null) {
      _auditFreq = _extractAnswered(auditC['frequency']);
      _auditQty  = _extractAnswered(auditC['quantity']);
      _auditHeavy = _extractAnswered(auditC['heavy']);
    }
    _drinkDaysPerWeek = _extractAnswered(draft['drinkingDaysPerWeek']);
    final dpd = _extractAnsweredDouble(draft['drinksPerDrinkingDay']);
    _drinksPerDay = dpd;
    _heavyDaysRecent = _extractAnswered(draft['heavyDrinkingDaysRecent']);
    final ld = draft['lastDrink'] as Map<String, dynamic>?;
    if (ld != null) {
      _lastDrinkState = ld['state']?.toString() ?? 'UNKNOWN';
      _lastDrinkDate = ld['date']?.toString();
    }
    final rd = draft['recoveryDirection'] as Map<String, dynamic>?;
    if (rd != null && rd['state'] == 'ANSWERED') {
      _recoveryDirection = rd['value']?.toString();
    }
    final mh = draft['mutualHelpPreference'] as Map<String, dynamic>?;
    if (mh != null && mh['state'] == 'ANSWERED') _mutualHelp = mh['value']?.toString() ?? 'UNSURE';
    final sp = draft['spiritualContentPreference'] as Map<String, dynamic>?;
    if (sp != null && sp['state'] == 'ANSWERED') _spiritual = sp['value']?.toString() ?? 'UNSURE';
  }

  int? _extractAnswered(dynamic field) {
    if (field is Map && field['state'] == 'ANSWERED') {
      return (field['value'] as num?)?.toInt();
    }
    return null;
  }

  double? _extractAnsweredDouble(dynamic field) {
    if (field is Map && field['state'] == 'ANSWERED') {
      return (field['value'] as num?)?.toDouble();
    }
    return null;
  }

  // ── Build draft payload ────────────────────────────────────────────────────
  Map<String, dynamic> _buildDraft() {
    Map<String, dynamic> auditResponse(int? val) {
      if (_auditMissing) return _preferNotToSay();
      if (val == null) return _notAnswered();
      return _answered(val);
    }

    Map<String, dynamic> intResponse(int? val) =>
        val == null ? _notAnswered() : _answered(val);
    Map<String, dynamic> doubleResponse(double? val) =>
        val == null ? _notAnswered() : _answered(val);

    return {
      'auditC': {
        'frequency': auditResponse(_auditFreq),
        'quantity':  auditResponse(_auditQty),
        'heavy':     auditResponse(_auditHeavy),
      },
      'drinkingDaysPerWeek':    intResponse(_drinkDaysPerWeek),
      'drinksPerDrinkingDay':   doubleResponse(_drinksPerDay),
      'heavyDrinkingDaysRecent': intResponse(_heavyDaysRecent),
      'lastDrink': _lastDrinkDate != null
          ? {'state': _lastDrinkState, 'date': _lastDrinkDate}
          : {'state': _lastDrinkState},
      'recoveryDirection': _recoveryDirection == null
          ? _notAnswered()
          : _answered(_recoveryDirection),
      'mutualHelpPreference': _answered(_mutualHelp),
      'spiritualContentPreference': _answered(_spiritual),
      'safetyDraft': {
        'schemaVersion': 'safety_draft_v1',
        'responses': {
          ..._safeBools,
          'priorWithdrawals': _priorWithdrawals,
          'previousWithdrawalSeizure': _prevSeizure,
          'previousWithdrawalDelirium': _prevDelirium,
          'similarHeavyRegularUseAtLeast3Months': _similarHeavy,
          'sedativeDependence': _sedativeDep,
          'dailyOrNearDailySedativeOrOpioidUse': _dailySedative,
          'priorSedativeOrOpioidWithdrawalSymptoms': _priorSedativeWd,
          'ageOver65': _ageOver65,
          'reductionStartedAt': null,
          'reductionPercent': null,
          'currentWithdrawalSymptoms': _withdrawalSymptoms,
          'pregnancy': _pregnancy,
          'otherSubstanceCategories': _otherSubstances,
          'seriousMedicalContexts': <String>[],
          'cssrs': _cssrs,
        },
      },
    };
  }

  // ── Save draft to server ───────────────────────────────────────────────────
  Future<bool> _saveDraft(int targetStep) async {
    final client = context.read<AudApiClient>();
    final result = await client.put('/api/v1/patient/onboarding/draft', {
      'expectedVersion': _version,
      'currentStep': _stepName(targetStep),
      'draftResponses': _buildDraft(),
    });
    if (result == null) return false;
    _version = (result['version'] as num?)?.toInt() ?? _version;
    return true;
  }

  // ── Navigation ─────────────────────────────────────────────────────────────
  Future<void> _next() async {
    if (_saving) return;
    setState(() { _saving = true; _error = null; });

    final ok = await _saveDraft(_step);
    if (!mounted) return;
    if (!ok) {
      setState(() { _saving = false; _error = 'Could not save — check your connection.'; });
      return;
    }

    if (_step < _kTotalSteps - 1) {
      setState(() { _step++; _saving = false; });
      _pageController.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
    } else {
      await _complete();
    }
  }

  void _prev() {
    if (_step > 0) {
      setState(() { _step--; });
      _pageController.previousPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
    } else {
      context.go('/login');
    }
  }

  Future<void> _complete() async {
    final client = context.read<AudApiClient>();

    // Submit the onboarding
    final submitResult = await client.post('/api/v1/patient/onboarding/submit', {
      'expectedVersion': _version,
    });
    if (!mounted) return;
    if (submitResult == null) {
      setState(() { _saving = false; _error = 'Submission failed. Please try again.'; });
      return;
    }
    final revisionId = submitResult['revisionId']?.toString();

    // Run safety evaluation
    await client.post('/api/v1/patient/onboarding/safety-evaluations', {});
    if (!mounted) return;

    // Complete onboarding
    final completeResult = await client.post('/api/v1/patient/onboarding/complete', {
      'authoritativeOnboardingRevisionId': revisionId,
      'expectedReductionSetupVersion': null,
    });
    if (!mounted) return;

    setState(() => _saving = false);

    final status = completeResult?['completionStatus']?.toString();
    if (status == 'COMPLETE' || status == 'PENDING_SAFETY_REVIEW') {
      context.go('/patient/home');
    } else {
      setState(() => _error = 'Setup incomplete (${status ?? 'unknown'}). Please try again.');
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────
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
          _buildProgressBar(),
          if (_error != null)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.error.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(_error!, style: const TextStyle(fontSize: 12, color: AppTheme.error)),
            ),
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _buildAuditC(),
                _buildDrinkingContext(),
                _buildRecoveryDirection(),
                _buildPreferences(),
                _buildSafety(),
              ],
            ),
          ),
          _buildNavButtons(),
        ]),
      ),
    );
  }

  Widget _buildHeader() {
    const titles = ['Alcohol screening', 'Drinking context', 'Recovery direction', 'Preferences', 'Safety check'];
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 16, 24, 0),
      child: Row(children: [
        IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: _prev),
        const SizedBox(width: 4),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Step ${_step + 1} of $_kTotalSteps',
              style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
          Text(titles[_step],
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
        ]),
      ]),
    );
  }

  Widget _buildProgressBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: LinearProgressIndicator(
          value: (_step + 1) / _kTotalSteps,
          backgroundColor: AppTheme.divider,
          color: AppTheme.primary,
          minHeight: 5,
        ),
      ),
    );
  }

  Widget _buildNavButtons() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: _saving ? null : _next,
          child: _saving
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : Text(_step == _kTotalSteps - 1 ? 'Complete setup' : 'Continue'),
        ),
      ),
    );
  }

  // ── Step 1: AUDIT-C ────────────────────────────────────────────────────────
  Widget _buildAuditC() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text(
          'Choose the answer that best fits. These three questions help set up your monitoring.',
          style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 20),
        _auditQuestion(
          label: 'How often did you have a drink containing alcohol in the past year?',
          options: const ['Never', '≤ Monthly', '2-4×/mo', '2-3×/wk', '4+×/wk'],
          value: _auditMissing ? null : _auditFreq,
          onChanged: (v) => setState(() { _auditFreq = v; _auditMissing = false; }),
        ),
        const SizedBox(height: 20),
        _auditQuestion(
          label: 'How many drinks did you have on a typical drinking day?',
          options: const ['1-2', '3-4', '5-6', '7-9', '10+'],
          value: _auditMissing ? null : _auditQty,
          onChanged: (v) => setState(() { _auditQty = v; _auditMissing = false; }),
        ),
        const SizedBox(height: 20),
        _auditQuestion(
          label: 'How often did you have 6 or more drinks on one occasion?',
          options: const ['Never', '< Monthly', 'Monthly', 'Weekly', 'Daily/near-daily'],
          value: _auditMissing ? null : _auditHeavy,
          onChanged: (v) => setState(() { _auditHeavy = v; _auditMissing = false; }),
        ),
        const SizedBox(height: 12),
        if (_auditFreq != null && _auditQty != null && _auditHeavy != null && !_auditMissing)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              'Screening context recorded: ${_auditFreq! + _auditQty! + _auditHeavy!}. This is not a diagnosis.',
              style: const TextStyle(fontSize: 12, color: AppTheme.primary),
            ),
          ),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: () => setState(() {
            _auditMissing = true;
            _auditFreq = null; _auditQty = null; _auditHeavy = null;
          }),
          icon: const Icon(Icons.remove_circle_outline, size: 16),
          label: const Text('Prefer not to answer these questions'),
        ),
        const SizedBox(height: 8),
      ]),
    );
  }

  Widget _auditQuestion({
    required String label,
    required List<String> options,
    required int? value,
    required ValueChanged<int> onChanged,
  }) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
      const SizedBox(height: 8),
      Wrap(spacing: 6, runSpacing: 6, children: List.generate(options.length, (i) => ChoiceChip(
        label: Text(options[i], style: const TextStyle(fontSize: 12)),
        selected: value == i,
        onSelected: (_) => onChanged(i),
        selectedColor: AppTheme.primary.withValues(alpha: 0.15),
        labelPadding: const EdgeInsets.symmetric(horizontal: 4),
      ))),
    ]);
  }

  // ── Step 2: Drinking context ───────────────────────────────────────────────
  Widget _buildDrinkingContext() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text(
          'Approximate answers are welcome. These help the safety step understand timing.',
          style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 20),
        _numericField(
          label: 'Drinking days per week (0–7)',
          value: _drinkDaysPerWeek?.toDouble(),
          min: 0, max: 7, integer: true,
          onChanged: (v) => setState(() => _drinkDaysPerWeek = v.round()),
        ),
        const SizedBox(height: 16),
        _numericField(
          label: 'Drinks on a typical drinking day',
          value: _drinksPerDay,
          min: 0, max: 30, integer: false,
          onChanged: (v) => setState(() => _drinksPerDay = v),
        ),
        const SizedBox(height: 16),
        _numericField(
          label: 'Recent heavy drinking days',
          value: _heavyDaysRecent?.toDouble(),
          min: 0, max: 30, integer: true,
          onChanged: (v) => setState(() => _heavyDaysRecent = v.round()),
        ),
        const SizedBox(height: 20),
        _sectionLabel('When was your last drink?'),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 6, children: [
          for (final opt in [
            ('KNOWN', 'I know the date'),
            ('APPROXIMATE', 'Approximately'),
            ('UNKNOWN', 'I don\'t know'),
            ('PREFER_NOT_TO_SAY', 'Prefer not to say'),
          ])
            ChoiceChip(
              label: Text(opt.$2, style: const TextStyle(fontSize: 12)),
              selected: _lastDrinkState == opt.$1,
              onSelected: (_) => setState(() => _lastDrinkState = opt.$1),
              selectedColor: AppTheme.primary.withValues(alpha: 0.15),
            ),
        ]),
        if (_lastDrinkState == 'KNOWN' || _lastDrinkState == 'APPROXIMATE') ...[
          const SizedBox(height: 12),
          InkWell(
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: DateTime.now(),
                firstDate: DateTime(2000),
                lastDate: DateTime.now(),
              );
              if (d != null) {
                setState(() => _lastDrinkDate = '${d.year}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}');
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                border: Border.all(color: AppTheme.divider),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(children: [
                const Icon(Icons.calendar_today_outlined, size: 16, color: AppTheme.textSecondary),
                const SizedBox(width: 10),
                Text(
                  _lastDrinkDate ?? 'Select date',
                  style: TextStyle(color: _lastDrinkDate == null ? AppTheme.textSecondary : AppTheme.textPrimary, fontSize: 14),
                ),
              ]),
            ),
          ),
        ],
        const SizedBox(height: 8),
      ]),
    );
  }

  Widget _numericField({
    required String label,
    required double? value,
    required double min,
    required double max,
    required bool integer,
    required ValueChanged<double> onChanged,
  }) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Expanded(child: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary))),
        if (value != null)
          Text(integer ? value.round().toString() : value.toStringAsFixed(1),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.primary)),
      ]),
      Slider(
        value: value ?? min,
        min: min, max: max,
        divisions: integer ? (max - min).round() : ((max - min) * 2).round(),
        onChanged: onChanged,
      ),
    ]);
  }

  // ── Step 3: Recovery direction ─────────────────────────────────────────────
  Widget _buildRecoveryDirection() {
    const options = [
      ('ABSTINENCE', 'Abstinence', 'I want support with stopping alcohol use.'),
      ('REDUCTION', 'Reduction', 'I want support with reducing alcohol use.'),
      ('UNSURE', 'I am unsure', 'I would like to keep this direction open for now.'),
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text(
          'This records your current direction. You can update it later.',
          style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 20),
        for (final opt in options) ...[
          InkWell(
            onTap: () => setState(() => _recoveryDirection = opt.$1),
            borderRadius: BorderRadius.circular(12),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border.all(
                  color: _recoveryDirection == opt.$1 ? AppTheme.primary : AppTheme.divider,
                  width: _recoveryDirection == opt.$1 ? 2 : 1,
                ),
                borderRadius: BorderRadius.circular(12),
                color: _recoveryDirection == opt.$1
                    ? AppTheme.primary.withValues(alpha: 0.05)
                    : AppTheme.surface,
              ),
              child: Row(children: [
                Icon(
                  _recoveryDirection == opt.$1 ? Icons.radio_button_checked : Icons.radio_button_off,
                  color: _recoveryDirection == opt.$1 ? AppTheme.primary : AppTheme.textSecondary,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(opt.$2, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
                  const SizedBox(height: 2),
                  Text(opt.$3, style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
                ])),
              ]),
            ),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 8),
      ]),
    );
  }

  // ── Step 4: Preferences ────────────────────────────────────────────────────
  Widget _buildPreferences() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text(
          'These choices describe content preferences and do not affect your safety assessment.',
          style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 24),
        _sectionLabel('Mutual-help preference'),
        const SizedBox(height: 8),
        _chipGroup(
          options: const [
            ('NONE', 'None'),
            ('AA_12_STEP', 'AA / 12-step'),
            ('ALTERNATIVE', 'Alternative'),
            ('UNSURE', 'Unsure'),
            ('PREFER_NOT_TO_SAY', 'Prefer not to say'),
          ],
          value: _mutualHelp,
          onChanged: (v) => setState(() => _mutualHelp = v),
        ),
        const SizedBox(height: 24),
        _sectionLabel('Spiritual content preference'),
        const SizedBox(height: 8),
        _chipGroup(
          options: const [
            ('ALLOW', 'Allow'),
            ('DO_NOT_ALLOW', 'Do not allow'),
            ('UNSURE', 'Unsure'),
          ],
          value: _spiritual,
          onChanged: (v) => setState(() => _spiritual = v),
        ),
        const SizedBox(height: 8),
      ]),
    );
  }

  Widget _chipGroup({
    required List<(String, String)> options,
    required String value,
    required ValueChanged<String> onChanged,
  }) {
    return Wrap(spacing: 8, runSpacing: 6, children: [
      for (final opt in options)
        ChoiceChip(
          label: Text(opt.$2, style: const TextStyle(fontSize: 12)),
          selected: value == opt.$1,
          onSelected: (_) => onChanged(opt.$1),
          selectedColor: AppTheme.primary.withValues(alpha: 0.15),
        ),
    ]);
  }

  // ── Step 5: Safety ─────────────────────────────────────────────────────────
  Widget _buildSafety() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.orange.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
          ),
          child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.warning_amber_rounded, size: 18, color: Colors.orange),
            SizedBox(width: 8),
            Expanded(child: Text(
              'Answer what you can. These responses are sent to a server-side safety evaluator. They do not produce a diagnosis.',
              style: TextStyle(fontSize: 12, color: Colors.orange),
            )),
          ]),
        ),
        const SizedBox(height: 20),
        _sectionLabel('Emergency and current symptoms'),
        const SizedBox(height: 10),
        for (final entry in [
          ('currentSeizure', 'Are you having a seizure now?'),
          ('severeConfusionOrDisorientation', 'Severe confusion or disorientation?'),
          ('hallucinations', 'Experiencing hallucinations?'),
          ('difficultyRemainingConscious', 'Difficulty remaining conscious?'),
          ('breathingDifficulty', 'Difficulty breathing?'),
          ('repeatedVomitingWithSevereIllness', 'Repeated vomiting with severe illness?'),
          ('currentSuicideAttempt', 'Is a suicide attempt happening now?'),
          ('currentSelfHarmMedicalEmergency', 'Current self-harm medical emergency?'),
          ('immediateSuicidePlanAndIntent', 'Immediate suicide plan and intent to act now?'),
        ])
          _boolRow(entry.$1, entry.$2),

        const SizedBox(height: 20),
        _sectionLabel('Withdrawal history'),
        const SizedBox(height: 10),
        _triStateRow('previousWithdrawalSeizure', 'Ever had a withdrawal seizure?',
            _prevSeizure, (v) => setState(() => _prevSeizure = v)),
        _triStateRow('previousWithdrawalDelirium', 'Ever had withdrawal delirium?',
            _prevDelirium, (v) => setState(() => _prevDelirium = v)),
        _triStateRow('similarHeavyRegularUseAtLeast3Months', 'Similar heavy regular use ≥ 3 months?',
            _similarHeavy, (v) => setState(() => _similarHeavy = v)),
        const SizedBox(height: 12),
        _sectionLabel('Prior alcohol withdrawals'),
        const SizedBox(height: 6),
        _chipGroup(
          options: const [('0', '0'), ('1_2', '1–2'), ('THREE_OR_MORE', '3+'), ('UNSURE', 'Unsure')],
          value: _priorWithdrawals,
          onChanged: (v) => setState(() => _priorWithdrawals = v),
        ),
        _triStateRow('ageOver65', 'Age over 65?', _ageOver65, (v) => setState(() => _ageOver65 = v)),

        const SizedBox(height: 20),
        _sectionLabel('Current alcohol use'),
        const SizedBox(height: 10),
        _boolRow('currentAlcoholUse', 'Currently using alcohol?'),
        _boolRow('cessation', 'Has drinking stopped completely?'),
        _boolRow('stableMedicalCondition', 'Stable medical condition to note?'),
        _boolRow('clinicianDirectedReview', 'Has a clinician directed a safety review?'),

        const SizedBox(height: 20),
        _sectionLabel('Pregnancy status'),
        const SizedBox(height: 8),
        _chipGroup(
          options: const [
            ('NO', 'Not pregnant'), ('PREGNANT', 'Pregnant'),
            ('POSSIBLY_PREGNANT', 'Possibly'), ('TRYING_TO_CONCEIVE', 'Trying to conceive'),
            ('PREFER_NOT_TO_SAY', 'Prefer not to say'),
          ],
          value: _pregnancy,
          onChanged: (v) => setState(() => _pregnancy = v),
        ),

        const SizedBox(height: 20),
        _sectionLabel('Other substances (select all)'),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 6, children: [
          for (final s in ['OPIOIDS', 'BENZODIAZEPINES', 'BARBITURATES', 'OTHER_SEDATIVES_OR_SLEEP_MEDICINES',
                           'STIMULANTS', 'OTHER_NONMEDICAL_OR_RECREATIONAL_DRUGS', 'NONE', 'PREFER_NOT_TO_SAY'])
            FilterChip(
              label: Text(_fmtEnum(s), style: const TextStyle(fontSize: 12)),
              selected: _otherSubstances.contains(s),
              onSelected: (sel) {
                setState(() {
                  if (s == 'NONE' || s == 'PREFER_NOT_TO_SAY') {
                    _otherSubstances = [s];
                  } else if (sel) {
                    _otherSubstances = _otherSubstances
                        .where((x) => x != 'NONE' && x != 'PREFER_NOT_TO_SAY').toList()
                      ..add(s);
                  } else {
                    _otherSubstances.remove(s);
                    if (_otherSubstances.isEmpty) _otherSubstances = ['NONE'];
                  }
                });
              },
            ),
        ]),

        const SizedBox(height: 20),
        _sectionLabel('Sedative / opioid context'),
        const SizedBox(height: 10),
        _triStateRow('sedativeDependence', 'Dependence on sedatives?', _sedativeDep, (v) => setState(() => _sedativeDep = v)),
        _triStateRow('dailyOrNearDailySedativeOrOpioidUse', 'Daily/near-daily sedative or opioid use?', _dailySedative, (v) => setState(() => _dailySedative = v)),
        _triStateRow('priorSedativeOrOpioidWithdrawalSymptoms', 'Prior sedative/opioid withdrawal symptoms?', _priorSedativeWd, (v) => setState(() => _priorSedativeWd = v)),

        const SizedBox(height: 20),
        _sectionLabel('Suicidal thoughts (C-SSRS)'),
        const SizedBox(height: 10),
        for (final entry in [
          ('item1', 'Wished you were dead or could go to sleep and not wake up?'),
          ('item2', 'Had thoughts of killing yourself?'),
          ('item3', 'Thought about how you might do this?'),
          ('item4', 'Had any intention of acting on these thoughts?'),
          ('item5', 'Started to work out the details of how to kill yourself?'),
          ('suicidalBehaviorPrevious3Months', 'Suicidal behavior in the previous 3 months?'),
        ])
          _cssrsRow(entry.$1, entry.$2),

        const SizedBox(height: 20),
        _sectionLabel('Current withdrawal symptoms'),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 6, children: [
          for (final sym in ['TREMOR', 'UNUSUAL_SWEATING', 'RACING_HEARTBEAT', 'NAUSEA_OR_VOMITING',
                             'SEVERE_RESTLESSNESS_OR_AGITATION', 'ANXIETY', 'INSOMNIA',
                             'ELEVATED_BLOOD_PRESSURE', 'HEADACHE', 'NONE'])
            FilterChip(
              label: Text(_fmtEnum(sym), style: const TextStyle(fontSize: 12)),
              selected: _withdrawalSymptoms.contains(sym) || (sym == 'NONE' && _withdrawalSymptoms.isEmpty),
              onSelected: (sel) {
                setState(() {
                  if (sym == 'NONE') {
                    _withdrawalSymptoms = [];
                  } else if (sel) {
                    _withdrawalSymptoms.add(sym);
                  } else {
                    _withdrawalSymptoms.remove(sym);
                  }
                });
              },
            ),
        ]),
        const SizedBox(height: 24),
      ]),
    );
  }

  Widget _boolRow(String key, String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Expanded(child: Text(label, style: const TextStyle(fontSize: 13, color: AppTheme.textPrimary))),
        const SizedBox(width: 12),
        Switch.adaptive(
          value: _safeBools[key] ?? false,
          onChanged: (v) => setState(() => _safeBools[key] = v),
          activeColor: AppTheme.primary,
        ),
      ]),
    );
  }

  Widget _triStateRow(String key, String label, String value, ValueChanged<String> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(fontSize: 13, color: AppTheme.textPrimary)),
        const SizedBox(height: 6),
        Row(children: [
          for (final opt in [('YES', 'Yes'), ('NO', 'No'), ('UNSURE', 'Unsure')]) ...[
            ChoiceChip(
              label: Text(opt.$2, style: const TextStyle(fontSize: 12)),
              selected: value == opt.$1,
              onSelected: (_) => onChanged(opt.$1),
              selectedColor: AppTheme.primary.withValues(alpha: 0.15),
            ),
            const SizedBox(width: 6),
          ],
        ]),
      ]),
    );
  }

  Widget _cssrsRow(String key, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(fontSize: 13, color: AppTheme.textPrimary)),
        const SizedBox(height: 6),
        Row(children: [
          for (final opt in [('YES', 'Yes'), ('NO', 'No'), ('UNSURE', 'Unsure')]) ...[
            ChoiceChip(
              label: Text(opt.$2, style: const TextStyle(fontSize: 12)),
              selected: _cssrs[key] == opt.$1,
              onSelected: (_) => setState(() => _cssrs[key] = opt.$1),
              selectedColor: AppTheme.primary.withValues(alpha: 0.15),
            ),
            const SizedBox(width: 6),
          ],
        ]),
      ]),
    );
  }

  Widget _sectionLabel(String text) =>
      Text(text, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.textPrimary));

  String _fmtEnum(String s) => s
      .replaceAll('_', ' ')
      .split(' ')
      .map((w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
      .join(' ');
}
