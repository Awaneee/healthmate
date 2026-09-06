import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/aud_provider.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageController = PageController();
  int _currentStep = 0;
  final int _totalSteps = 4;

  // Step 1
  final _nameCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  DateTime? _dob;
  String _gender = 'Male';
  final _heightCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();

  // Step 2
  bool _hasUsed = true;
  String _substance = 'Alcohol';
  String _frequency = 'Daily';
  String _route = 'Oral';
  DateTime? _lastUse;

  // Step 3
  bool _hasQuitBefore = false;
  bool _hasRelapsed = false;
  bool _inTreatment = false;
  String _goal = 'Stay substance-free';

  // Step 4
  final List<String> _triggers = [];
  double _cravingFreq = 3;
  double _cravingIntensity = 4;
  double _stressLevel = 5;
  double _sleepQuality = 6;

  Future<void> _next() async {
    if (_currentStep < _totalSteps - 1) {
      setState(() => _currentStep++);
      _pageController.nextPage(duration: const Duration(milliseconds: 350), curve: Curves.easeInOut);
    } else {
      // Provision backend account before entering the app
      await context.read<AudProvider>().selfProvision();
      if (!mounted) return;
      context.go('/patient/home');
    }
  }

  void _prev() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
      _pageController.previousPage(duration: const Duration(milliseconds: 350), curve: Curves.easeInOut);
    } else {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildProgressBar(),
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildStep1(),
                  _buildStep2(),
                  _buildStep3(),
                  _buildStep4(),
                ],
              ),
            ),
            _buildNavButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final titles = ['About You', 'Substance Use', 'Recovery History', 'Triggers & Wellbeing'];
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
      child: Row(
        children: [
          IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: _prev),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Step ${_currentStep + 1} of $_totalSteps',
                style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
            Text(titles[_currentStep],
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
          ]),
        ],
      ),
    );
  }

  Widget _buildProgressBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: LinearProgressIndicator(
          value: (_currentStep + 1) / _totalSteps,
          backgroundColor: AppTheme.divider,
          color: AppTheme.primary,
          minHeight: 6,
        ),
      ),
    );
  }

  Widget _buildNavButtons() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: _next,
          child: Text(_currentStep == _totalSteps - 1 ? 'Get Started' : 'Continue'),
        ),
      ),
    );
  }

  Widget _buildStep1() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Tell us about yourself', style: TextStyle(fontSize: 15, color: AppTheme.textSecondary)),
        const SizedBox(height: 20),
        _field('Full Name', _nameCtrl, hint: 'e.g. Aarav Sharma'),
        const SizedBox(height: 14),
        _field('Age', _ageCtrl, hint: 'e.g. 24', keyboardType: TextInputType.number),
        const SizedBox(height: 14),
        _label('Gender'),
        const SizedBox(height: 8),
        Wrap(spacing: 8, children: ['Male', 'Female', 'Non-binary', 'Prefer not to say'].map((g) => ChoiceChip(
          label: Text(g),
          selected: _gender == g,
          onSelected: (_) => setState(() => _gender = g),
        )).toList()),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: _field('Height (cm)', _heightCtrl, hint: '175', keyboardType: TextInputType.number)),
          const SizedBox(width: 12),
          Expanded(child: _field('Weight (kg)', _weightCtrl, hint: '70', keyboardType: TextInputType.number)),
        ]),
        const SizedBox(height: 14),
        _label('Date of Birth'),
        const SizedBox(height: 8),
        InkWell(
          onTap: () async {
            final d = await showDatePicker(
              context: context,
              initialDate: DateTime(2000),
              firstDate: DateTime(1920),
              lastDate: DateTime.now(),
            );
            if (d != null) setState(() => _dob = d);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              border: Border.all(color: AppTheme.divider),
              borderRadius: BorderRadius.circular(12),
              color: AppTheme.surface,
            ),
            child: Row(children: [
              const Icon(Icons.calendar_today_outlined, size: 18, color: AppTheme.textSecondary),
              const SizedBox(width: 10),
              Text(_dob == null ? 'Select date' : '${_dob!.day}/${_dob!.month}/${_dob!.year}',
                  style: TextStyle(color: _dob == null ? AppTheme.textSecondary : AppTheme.textPrimary)),
            ]),
          ),
        ),
        const SizedBox(height: 8),
      ]),
    );
  }

  Widget _buildStep2() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Your substance use history', style: TextStyle(fontSize: 15, color: AppTheme.textSecondary)),
        const SizedBox(height: 20),
        _label('Have you used substances?'),
        Row(children: [
          Expanded(child: RadioListTile<bool>(
            title: const Text('Yes'), value: true, groupValue: _hasUsed,
            onChanged: (v) => setState(() => _hasUsed = v!),
            contentPadding: EdgeInsets.zero,
          )),
          Expanded(child: RadioListTile<bool>(
            title: const Text('No'), value: false, groupValue: _hasUsed,
            onChanged: (v) => setState(() => _hasUsed = v!),
            contentPadding: EdgeInsets.zero,
          )),
        ]),
        if (_hasUsed) ...[
          const SizedBox(height: 14),
          _label('Primary substance'),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: _substance,
            decoration: const InputDecoration(),
            items: ['Alcohol', 'Cannabis', 'Opioids', 'Stimulants', 'Nicotine', 'Benzodiazepines', 'Other']
                .map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
            onChanged: (v) => setState(() => _substance = v!),
          ),
          const SizedBox(height: 14),
          _label('Frequency of use'),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: ['Daily', 'Several times/week', 'Weekly', 'Monthly'].map((f) => ChoiceChip(
            label: Text(f),
            selected: _frequency == f,
            onSelected: (_) => setState(() => _frequency = f),
          )).toList()),
          const SizedBox(height: 14),
          _label('Route of administration'),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: ['Oral', 'Inhalation', 'Injection', 'Nasal', 'Other'].map((r) => ChoiceChip(
            label: Text(r),
            selected: _route == r,
            onSelected: (_) => setState(() => _route = r),
          )).toList()),
          const SizedBox(height: 14),
          _label('Date of last use'),
          const SizedBox(height: 8),
          InkWell(
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: DateTime.now(),
                firstDate: DateTime(2000),
                lastDate: DateTime.now(),
              );
              if (d != null) setState(() => _lastUse = d);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                border: Border.all(color: AppTheme.divider),
                borderRadius: BorderRadius.circular(12),
                color: AppTheme.surface,
              ),
              child: Row(children: [
                const Icon(Icons.calendar_today_outlined, size: 18, color: AppTheme.textSecondary),
                const SizedBox(width: 10),
                Text(_lastUse == null ? 'Select date' : '${_lastUse!.day}/${_lastUse!.month}/${_lastUse!.year}',
                    style: TextStyle(color: _lastUse == null ? AppTheme.textSecondary : AppTheme.textPrimary)),
              ]),
            ),
          ),
        ],
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: _next,
          icon: const Icon(Icons.skip_next_rounded, size: 16),
          label: const Text('Skip this section'),
        ),
        const SizedBox(height: 8),
      ]),
    );
  }

  Widget _buildStep3() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Your recovery journey so far', style: TextStyle(fontSize: 15, color: AppTheme.textSecondary)),
        const SizedBox(height: 20),
        _switchRow('Attempted to quit before?', _hasQuitBefore, (v) => setState(() => _hasQuitBefore = v)),
        _switchRow('Previous relapses?', _hasRelapsed, (v) => setState(() => _hasRelapsed = v)),
        _switchRow('Currently in treatment?', _inTreatment, (v) => setState(() => _inTreatment = v)),
        const SizedBox(height: 20),
        _label('Current recovery goal'),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          'Stay substance-free',
          'Reduce use gradually',
          'Manage withdrawal',
          'Maintain sobriety',
        ].map((g) => ChoiceChip(
          label: Text(g),
          selected: _goal == g,
          onSelected: (_) => setState(() => _goal = g),
        )).toList()),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: _next,
          icon: const Icon(Icons.skip_next_rounded, size: 16),
          label: const Text('Skip this section'),
        ),
        const SizedBox(height: 8),
      ]),
    );
  }

  Widget _buildStep4() {
    final allTriggers = ['Stress', 'Social situations', 'Loneliness', 'Boredom', 'Peer pressure', 'Anxiety', 'Sleep problems', 'Work pressure'];
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Help us personalise your support', style: TextStyle(fontSize: 15, color: AppTheme.textSecondary)),
        const SizedBox(height: 20),
        _label('Common triggers (select all that apply)'),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 6, children: allTriggers.map((t) => FilterChip(
          label: Text(t),
          selected: _triggers.contains(t),
          onSelected: (v) => setState(() => v ? _triggers.add(t) : _triggers.remove(t)),
        )).toList()),
        const SizedBox(height: 20),
        _sliderRow('Craving frequency', _cravingFreq, 'Rare', 'Very frequent', (v) => setState(() => _cravingFreq = v)),
        _sliderRow('Craving intensity', _cravingIntensity, 'Mild', 'Severe', (v) => setState(() => _cravingIntensity = v)),
        _sliderRow('Stress level', _stressLevel, 'Low', 'Very high', (v) => setState(() => _stressLevel = v)),
        _sliderRow('Sleep quality', _sleepQuality, 'Poor', 'Excellent', (v) => setState(() => _sleepQuality = v)),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.primary.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.primary.withValues(alpha: 0.2)),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.info_outline_rounded, size: 18, color: AppTheme.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Your answers help HealthMate personalise your experience and support. They are not a substitute for professional medical assessment.',
                style: TextStyle(fontSize: 12, color: AppTheme.primary.withValues(alpha: 0.8)),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 8),
      ]),
    );
  }

  Widget _field(String label, TextEditingController ctrl, {String? hint, TextInputType? keyboardType}) {
    return TextFormField(
      controller: ctrl,
      keyboardType: keyboardType,
      decoration: InputDecoration(labelText: label, hintText: hint),
    );
  }

  Widget _label(String text) =>
      Text(text, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary));

  Widget _switchRow(String label, bool value, ValueChanged<bool> onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label, style: const TextStyle(fontSize: 14, color: AppTheme.textPrimary)),
        Switch(value: value, onChanged: onChanged, activeColor: AppTheme.primary),
      ]),
    );
  }

  Widget _sliderRow(String label, double value, String min, String max, ValueChanged<double> onChanged) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
        Text('${value.round()}/10', style: const TextStyle(fontSize: 14, color: AppTheme.primary, fontWeight: FontWeight.w600)),
      ]),
      Slider(value: value, min: 0, max: 10, divisions: 10, onChanged: onChanged),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(min, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
        Text(max, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
      ]),
      const SizedBox(height: 12),
    ]);
  }
}
