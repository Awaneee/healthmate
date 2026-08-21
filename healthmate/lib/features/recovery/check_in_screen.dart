import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/patient_provider.dart';
import '../../models/check_in.dart';
import '../../shared/widgets/app_card.dart';

class CheckInScreen extends StatefulWidget {
  const CheckInScreen({super.key});

  @override
  State<CheckInScreen> createState() => _CheckInScreenState();
}

class _CheckInScreenState extends State<CheckInScreen> {
  double _craving = 3;
  double _stress = 5;
  double _mood = 7;
  double _sleep = 6;
  bool _triggerExposure = false;
  bool _substanceUse = false;
  final _notesCtrl = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final auth = context.read<AuthProvider>();
    final checkIn = CheckIn(
      id: const Uuid().v4(),
      patientId: auth.currentUser!.id,
      createdAt: DateTime.now(),
      cravingLevel: _craving.round(),
      stressLevel: _stress.round(),
      moodLevel: _mood.round(),
      sleepQuality: _sleep.round(),
      triggerExposure: _triggerExposure,
      substanceUse: _substanceUse,
      notes: _notesCtrl.text.isNotEmpty ? _notesCtrl.text : null,
    );
    await context.read<PatientProvider>().saveCheckIn(checkIn);
    if (!mounted) return;
    _showCompletionDialog();
  }

  void _showCompletionDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppTheme.success.withValues(alpha: 0.1), shape: BoxShape.circle),
            child: const Icon(Icons.check_circle_rounded, color: AppTheme.success, size: 48),
          ),
          const SizedBox(height: 16),
          const Text('Check-in Complete!', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
          const SizedBox(height: 8),
          const Text('Great work logging in today. Consistency is key to recovery.', textAlign: TextAlign.center, style: TextStyle(color: AppTheme.textSecondary)),
        ]),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () { Navigator.pop(context); context.go('/patient/recovery'); },
              child: const Text('Done'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(title: const Text('Daily Check-in')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('How are you feeling today?', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
          const SizedBox(height: 4),
          Text('${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}', style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
          const SizedBox(height: 24),

          AppCard(padding: const EdgeInsets.all(20), child: Column(children: [
            _SliderRow('Craving Level', _craving, Icons.local_fire_department_rounded, AppTheme.error, (v) => setState(() => _craving = v)),
            const SizedBox(height: 16),
            _SliderRow('Stress Level', _stress, Icons.bolt_rounded, Colors.orange, (v) => setState(() => _stress = v)),
            const SizedBox(height: 16),
            _SliderRow('Mood', _mood, Icons.sentiment_satisfied_rounded, AppTheme.success, (v) => setState(() => _mood = v)),
            const SizedBox(height: 16),
            _SliderRow('Sleep Quality (last night)', _sleep, Icons.bedtime_rounded, AppTheme.primary, (v) => setState(() => _sleep = v)),
          ])),

          const SizedBox(height: 16),
          AppCard(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Events Today', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
            const SizedBox(height: 14),
            _SwitchRow('Exposed to a trigger?', _triggerExposure, (v) => setState(() => _triggerExposure = v)),
            const Divider(height: 20),
            _SwitchRow('Any substance use?', _substanceUse, (v) => setState(() => _substanceUse = v)),
            if (_substanceUse) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Thank you for being honest. This information helps your care team support you better. There is no judgment here.',
                  style: TextStyle(fontSize: 13, color: AppTheme.primary, height: 1.4),
                ),
              ),
            ],
          ])),

          const SizedBox(height: 16),
          AppCard(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Notes (optional)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
            const SizedBox(height: 12),
            TextField(
              controller: _notesCtrl,
              maxLines: 4,
              decoration: const InputDecoration(hintText: 'Anything on your mind today?'),
            ),
          ])),

          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Complete Check-in'),
            ),
          ),
          const SizedBox(height: 24),
        ]),
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  final String label;
  final double value;
  final IconData icon;
  final Color color;
  final ValueChanged<double> onChanged;

  const _SliderRow(this.label, this.value, this.icon, this.color, this.onChanged);

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Row(children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 8),
        Expanded(child: Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary))),
        Text('${value.round()}/10', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: color)),
      ]),
      Slider(value: value, min: 0, max: 10, divisions: 10, activeColor: color, onChanged: onChanged),
    ]);
  }
}

class _SwitchRow extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SwitchRow(this.label, this.value, this.onChanged);

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Expanded(child: Text(label, style: const TextStyle(fontSize: 14, color: AppTheme.textPrimary))),
      Switch(value: value, onChanged: onChanged, activeColor: AppTheme.primary),
    ]);
  }
}
