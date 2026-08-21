import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/patient_provider.dart';
import '../../providers/doctor_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/patient.dart';
import '../../models/doctor.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/loading_widget.dart';

class DoctorPatientDetailScreen extends StatefulWidget {
  final String patientId;
  const DoctorPatientDetailScreen({super.key, required this.patientId});

  @override
  State<DoctorPatientDetailScreen> createState() => _DoctorPatientDetailScreenState();
}

class _DoctorPatientDetailScreenState extends State<DoctorPatientDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _noteCtrl = TextEditingController();
  Patient? _patient;

  final List<String> _tabs = ['Overview', 'EEG/ECG', 'Check-ins', 'Timeline', 'Notes'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final patientProvider = context.read<PatientProvider>();
      final doctorProvider = context.read<DoctorProvider>();
      final p = await patientProvider.getPatient(widget.patientId);
      if (mounted) setState(() => _patient = p);
      if (mounted) doctorProvider.loadNotesForPatient(widget.patientId);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = _patient;

    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        title: Text(p?.name ?? 'Patient Details'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: _tabs.map((t) => Tab(text: t)).toList(),
          labelColor: AppTheme.primary,
          unselectedLabelColor: AppTheme.textSecondary,
          indicatorColor: AppTheme.primary,
        ),
      ),
      body: p == null
          ? const LoadingWidget()
          : TabBarView(
              controller: _tabController,
              children: [
                _OverviewTab(patient: p),
                _EEGECGTab(patient: p),
                _CheckInsTab(patient: p),
                _TimelineTab(patient: p),
                _NotesTab(patient: p),
              ],
            ),
    );
  }
}

extension on PatientProvider {
  Future<Patient> getPatient(String id) async {
    await loadPatientData(id);
    return patient!;
  }
}

class _OverviewTab extends StatelessWidget {
  final Patient patient;
  const _OverviewTab({required this.patient});

  @override
  Widget build(BuildContext context) {
    final r = patient.recoveryProfile;
    final s = patient.substanceHistory;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _Section('Basic Information', [
          _Row('Name', patient.name),
          _Row('Age', '${patient.age}'),
          _Row('Gender', patient.gender),
          _Row('Height', '${patient.height} cm'),
          _Row('Weight', '${patient.weight} kg'),
        ]),
        const SizedBox(height: 16),
        _Section('Substance History', [
          _Row('Primary Substance', s.substanceType ?? 'None'),
          _Row('Duration of Use', s.durationOfUse ?? '—'),
          _Row('Frequency', s.frequency ?? '—'),
          _Row('Last Use', s.lastUseDate != null ? DateFormat('MMM d, yyyy').format(s.lastUseDate!) : '—'),
        ]),
        const SizedBox(height: 16),
        _Section('Recovery Status', [
          _Row('Sober Days', '${r.soberDays}'),
          _Row('Current Goal', r.currentGoal),
          _Row('In Treatment', r.currentlyInTreatment ? 'Yes' : 'No'),
          _Row('Previous Relapses', '${r.numberOfPreviousRelapses}'),
          _Row('Craving Intensity', '${r.cravingIntensity}/10'),
          _Row('Stress Level', '${r.stressLevel}/10'),
          _Row('Mood Level', '${r.moodLevel}/10'),
        ]),
        const SizedBox(height: 16),
        _Section('Triggers', patient.recoveryProfile.commonTriggers.isEmpty
            ? [const Text('None recorded', style: TextStyle(fontSize: 13, color: AppTheme.textSecondary))]
            : [Wrap(spacing: 8, runSpacing: 6, children: patient.recoveryProfile.commonTriggers.map((t) =>
                Chip(label: Text(t, style: const TextStyle(fontSize: 12)))).toList())]),
      ]),
    );
  }
}

class _EEGECGTab extends StatelessWidget {
  final Patient patient;
  const _EEGECGTab({required this.patient});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PatientProvider>();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('EEG Recordings', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
        const SizedBox(height: 10),
        ...provider.eegRecords.map((r) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: AppCard(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.psychology_rounded, color: AppTheme.eegColor, size: 18),
              const SizedBox(width: 8),
              Text(DateFormat('MMM d, yyyy · h:mm a').format(r.recordedAt), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            ]),
            const SizedBox(height: 8),
            _Row('Channels', '${r.channelCount}'),
            _Row('Quality', r.signalQuality),
            if (r.aiAnalysis != null) ...[
              _Row('CNN-LSTM', '${r.aiAnalysis!.cnnLstmClassification} (${(r.aiAnalysis!.cnnLstmConfidence * 100).round()}%)'),
            ],
          ])),
        )),
        const SizedBox(height: 8),
        const Text('ECG Recordings', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
        const SizedBox(height: 10),
        ...provider.ecgRecords.map((r) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: AppCard(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.monitor_heart_rounded, color: AppTheme.ecgColor, size: 18),
              const SizedBox(width: 8),
              Text(DateFormat('MMM d, yyyy · h:mm a').format(r.recordedAt), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            ]),
            const SizedBox(height: 8),
            _Row('Heart Rate', '${r.heartRate} BPM'),
            _Row('Rhythm', r.rhythm),
            _Row('Quality', r.signalQuality),
          ])),
        )),
      ]),
    );
  }
}

class _CheckInsTab extends StatelessWidget {
  final Patient patient;
  const _CheckInsTab({required this.patient});

  @override
  Widget build(BuildContext context) {
    final checkIns = context.watch<PatientProvider>().checkIns;
    if (checkIns.isEmpty) return const EmptyStateWidget(icon: Icons.checklist_rounded, title: 'No check-ins yet');

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemCount: checkIns.length,
      itemBuilder: (_, i) {
        final c = checkIns[i];
        return AppCard(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(DateFormat('MMM d, yyyy · h:mm a').format(c.createdAt),
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.textPrimary)),
            const SizedBox(height: 10),
            Row(children: [
              _ScoreChip('Craving', c.cravingLevel, AppTheme.error),
              _ScoreChip('Stress', c.stressLevel, Colors.orange),
              _ScoreChip('Mood', c.moodLevel, AppTheme.success),
              _ScoreChip('Sleep', c.sleepQuality, AppTheme.primary),
            ]),
            if (c.notes != null) ...[
              const SizedBox(height: 8),
              Text(c.notes!, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary, fontStyle: FontStyle.italic)),
            ],
          ]),
        );
      },
    );
  }
}

class _ScoreChip extends StatelessWidget {
  final String label;
  final int score;
  final Color color;
  const _ScoreChip(this.label, this.score, this.color);

  @override
  Widget build(BuildContext context) {
    return Expanded(child: Column(children: [
      Text('$score', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: color)),
      Text(label, style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary)),
    ]));
  }
}

class _TimelineTab extends StatelessWidget {
  final Patient patient;
  const _TimelineTab({required this.patient});

  @override
  Widget build(BuildContext context) {
    final events = [
      _TimelineEvent(DateTime.now(), 'EEG recorded', Icons.psychology_rounded, AppTheme.eegColor),
      _TimelineEvent(DateTime.now().subtract(const Duration(hours: 2)), 'ECG recorded', Icons.monitor_heart_rounded, AppTheme.ecgColor),
      _TimelineEvent(DateTime.now().subtract(const Duration(hours: 3)), 'Daily check-in completed', Icons.checklist_rounded, AppTheme.success),
      _TimelineEvent(DateTime.now().subtract(const Duration(days: 1)), 'Doctor note added', Icons.note_rounded, AppTheme.primary),
      _TimelineEvent(DateTime.now().subtract(const Duration(days: 2)), 'Recovery check-in', Icons.self_improvement_rounded, AppTheme.secondary),
      _TimelineEvent(DateTime.now().subtract(const Duration(days: 4)), 'EEG recorded', Icons.psychology_rounded, AppTheme.eegColor),
      _TimelineEvent(DateTime.now().subtract(const Duration(days: 5)), 'Sensor reading', Icons.sensors_rounded, AppTheme.sensorColor),
    ];

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: events.length,
      itemBuilder: (_, i) => _TimelineItem(event: events[i], isLast: i == events.length - 1),
    );
  }
}

class _TimelineEvent {
  final DateTime time;
  final String title;
  final IconData icon;
  final Color color;
  const _TimelineEvent(this.time, this.title, this.icon, this.color);
}

class _TimelineItem extends StatelessWidget {
  final _TimelineEvent event;
  final bool isLast;
  const _TimelineItem({required this.event, required this.isLast});

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('MMM d · h:mm a');
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Column(children: [
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(color: event.color.withValues(alpha: 0.1), shape: BoxShape.circle),
          child: Icon(event.icon, color: event.color, size: 18),
        ),
        if (!isLast) Container(width: 2, height: 40, color: AppTheme.divider),
      ]),
      const SizedBox(width: 12),
      Expanded(child: Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(event.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
          Text(fmt.format(event.time), style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
        ]),
      )),
    ]);
  }
}

class _NotesTab extends StatefulWidget {
  final Patient patient;
  const _NotesTab({required this.patient});

  @override
  State<_NotesTab> createState() => _NotesTabState();
}

class _NotesTabState extends State<_NotesTab> {
  final _ctrl = TextEditingController();

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  Future<void> _save() async {
    if (_ctrl.text.trim().isEmpty) return;
    final auth = context.read<AuthProvider>();
    final doctorProvider = context.read<DoctorProvider>();
    final note = DoctorNote(
      id: const Uuid().v4(),
      patientId: widget.patient.id,
      doctorId: auth.currentUser!.id,
      content: _ctrl.text.trim(),
      createdAt: DateTime.now(),
    );
    await doctorProvider.saveNote(note);
    _ctrl.clear();
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Note saved')));
  }

  @override
  Widget build(BuildContext context) {
    final notes = context.watch<DoctorProvider>().notesForPatient(widget.patient.id);
    final fmt = DateFormat('MMM d, yyyy · h:mm a');

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AppCard(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Add Clinical Note', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
            const SizedBox(height: 12),
            TextField(
              controller: _ctrl,
              maxLines: 5,
              decoration: const InputDecoration(hintText: 'Write your clinical observation here...'),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save_rounded, size: 18),
                label: const Text('Save Note'),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 20),
        Text('${notes.length} Notes', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
        const SizedBox(height: 12),
        if (notes.isEmpty)
          const EmptyStateWidget(icon: Icons.note_outlined, title: 'No notes yet', subtitle: 'Add your first clinical note above')
        else
          ...notes.map((n) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AppCard(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Icon(Icons.medical_services_rounded, size: 16, color: AppTheme.primary),
                  const SizedBox(width: 8),
                  Text(fmt.format(n.createdAt), style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                ]),
                const SizedBox(height: 10),
                Text(n.content, style: const TextStyle(fontSize: 14, color: AppTheme.textPrimary, height: 1.5)),
              ]),
            ),
          )),
      ]),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _Section(this.title, this.children);

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
        const SizedBox(height: 10),
        ...children,
      ]),
    );
  }
}

class _Row extends StatelessWidget {
  final String label, value;
  const _Row(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label, style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
        Flexible(child: Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary), textAlign: TextAlign.right)),
      ]),
    );
  }
}
