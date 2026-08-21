import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/doctor_provider.dart';
import '../../models/patient.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/demo_badge.dart';
import '../../shared/widgets/loading_widget.dart';

class DoctorDashboardScreen extends StatefulWidget {
  const DoctorDashboardScreen({super.key});

  @override
  State<DoctorDashboardScreen> createState() => _DoctorDashboardScreenState();
}

class _DoctorDashboardScreenState extends State<DoctorDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      context.read<DoctorProvider>().loadDoctorData(auth.currentUser!.id);
    });
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DoctorProvider>();
    final doctor = provider.doctor;

    return Scaffold(
      backgroundColor: AppTheme.surface,
      body: provider.isLoading
          ? const LoadingWidget(message: 'Loading dashboard...')
          : RefreshIndicator(
              onRefresh: () async {
                final auth = context.read<AuthProvider>();
                await context.read<DoctorProvider>().loadDoctorData(auth.currentUser!.id);
              },
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(child: _buildHeader(doctor?.name ?? 'Doctor')),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        _buildStats(provider),
                        const SizedBox(height: 20),
                        const Text('My Patients', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
                        const SizedBox(height: 12),
                        ...provider.patients.map((p) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _PatientCard(patient: p, onTap: () => context.go('/doctor/home/patient/${p.id}')),
                        )),
                        const SizedBox(height: 80),
                      ]),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildHeader(String name) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF00695C), Color(0xFF00897B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${_greeting()},', style: TextStyle(fontSize: 15, color: Colors.white.withValues(alpha: 0.8))),
          const SizedBox(height: 2),
          Text(name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white)),
        ]),
        const DemoBadge(),
      ]),
    );
  }

  Widget _buildStats(DoctorProvider provider) {
    final d = provider.doctor;
    return Row(children: [
      _StatCard('Total Patients', '${d?.totalPatients ?? 0}', Icons.people_rounded, AppTheme.primary),
      const SizedBox(width: 12),
      _StatCard('Needs Review', '${d?.requiresReview ?? 0}', Icons.pending_actions_rounded, AppTheme.warning),
      const SizedBox(width: 12),
      _StatCard("Today's Rec.", '${d?.todayRecordings ?? 0}', Icons.today_rounded, AppTheme.secondary),
    ]);
  }
}

class _StatCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;

  const _StatCard(this.label, this.value, this.icon, this.color);

  @override
  Widget build(BuildContext context) {
    return Expanded(child: AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 6),
        Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppTheme.textPrimary)),
        Text(label, style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary), textAlign: TextAlign.center),
      ]),
    ));
  }
}

class _PatientCard extends StatelessWidget {
  final Patient patient;
  final VoidCallback onTap;

  const _PatientCard({required this.patient, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final soberDays = patient.recoveryProfile.soberDays;
    final needsReview = soberDays < 7 || patient.recoveryProfile.cravingIntensity > 6;
    final fmt = DateFormat('h:mm a');

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Row(children: [
        CircleAvatar(
          radius: 24,
          backgroundColor: AppTheme.primary.withValues(alpha: 0.1),
          child: Text(patient.name[0], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.primary)),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(patient.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
          const SizedBox(height: 2),
          Text('Age ${patient.age} · ${patient.substanceHistory.substanceType ?? "Recovery"}',
              style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
          const SizedBox(height: 6),
          Row(children: [
            _Tag('EEG: Today', AppTheme.eegColor),
            const SizedBox(width: 6),
            _Tag('Check-in: ${fmt.format(DateTime.now().subtract(const Duration(hours: 2)))}', AppTheme.secondary),
          ]),
        ])),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          if (needsReview)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: AppTheme.warning.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
              child: const Text('Requires Review', style: TextStyle(fontSize: 10, color: AppTheme.warning, fontWeight: FontWeight.w700)),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: AppTheme.success.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
              child: const Text('On Track', style: TextStyle(fontSize: 10, color: AppTheme.success, fontWeight: FontWeight.w700)),
            ),
          const SizedBox(height: 8),
          const Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary),
        ]),
      ]),
    );
  }
}

class _Tag extends StatelessWidget {
  final String label;
  final Color color;
  const _Tag(this.label, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(4)),
      child: Text(label, style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w500)),
    );
  }
}
