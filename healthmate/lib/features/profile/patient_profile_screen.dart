import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/patient_provider.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/loading_widget.dart';

class PatientProfileScreen extends StatelessWidget {
  const PatientProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PatientProvider>();
    final patient = provider.patient;

    if (provider.isLoading || patient == null) return const Scaffold(body: LoadingWidget());

    final r = patient.recoveryProfile;
    final s = patient.substanceHistory;

    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(title: const Text('My Profile')),
      body: SingleChildScrollView(
        child: Column(children: [
          // Header
          Container(
            padding: const EdgeInsets.all(24),
            color: AppTheme.cardBg,
            child: Column(children: [
              CircleAvatar(
                radius: 40,
                backgroundColor: AppTheme.primary.withValues(alpha: 0.1),
                child: Text(patient.name[0], style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700, color: AppTheme.primary)),
              ),
              const SizedBox(height: 14),
              Text(patient.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
              Text(patient.email, style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
              const SizedBox(height: 16),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                _StatPill('${r.soberDays} days', 'Sober', AppTheme.success),
                const SizedBox(width: 12),
                _StatPill('${r.cravingIntensity}/10', 'Craving', AppTheme.warning),
                const SizedBox(width: 12),
                _StatPill('${r.moodLevel}/10', 'Mood', AppTheme.primary),
              ]),
            ]),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _InfoSection('Personal Information', [
                _InfoRow('Age', '${patient.age}'),
                _InfoRow('Gender', patient.gender),
                _InfoRow('Height', '${patient.height} cm'),
                _InfoRow('Weight', '${patient.weight} kg'),
                _InfoRow('Date of Birth', '${patient.dateOfBirth.day}/${patient.dateOfBirth.month}/${patient.dateOfBirth.year}'),
              ]),
              const SizedBox(height: 12),
              _InfoSection('Recovery Information', [
                _InfoRow('Current Goal', r.currentGoal),
                _InfoRow('Sober Days', '${r.soberDays}'),
                _InfoRow('In Treatment', r.currentlyInTreatment ? 'Yes' : 'No'),
                if (r.currentMedications.isNotEmpty) _InfoRow('Medications', r.currentMedications.join(', ')),
              ]),
              const SizedBox(height: 12),
              _InfoSection('Substance History', [
                _InfoRow('Substance', s.substanceType ?? 'None reported'),
                _InfoRow('Duration', s.durationOfUse ?? '—'),
                _InfoRow('Frequency', s.frequency ?? '—'),
              ]),
              const SizedBox(height: 24),
              SizedBox(width: double.infinity, child: OutlinedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.edit_rounded, size: 18),
                label: const Text('Edit Profile'),
              )),
              const SizedBox(height: 10),
              SizedBox(width: double.infinity, child: OutlinedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.medical_services_outlined, size: 18),
                label: const Text('Edit Recovery Information'),
              )),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    await context.read<AuthProvider>().logout();
                    if (context.mounted) context.go('/login');
                  },
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: const Text('Logout'),
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error, foregroundColor: Colors.white),
                ),
              ),
              const SizedBox(height: 40),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final String value, label;
  final Color color;
  const _StatPill(this.value, this.label, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
      child: Column(children: [
        Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: color)),
        Text(label, style: TextStyle(fontSize: 10, color: color.withValues(alpha: 0.8))),
      ]),
    );
  }
}

class _InfoSection extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _InfoSection(this.title, this.children);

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

class _InfoRow extends StatelessWidget {
  final String label, value;
  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label, style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
        Flexible(child: Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary), textAlign: TextAlign.right)),
      ]),
    );
  }
}
