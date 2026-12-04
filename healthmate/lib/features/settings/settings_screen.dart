import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/aud_provider.dart';
import '../../providers/chatbot_provider.dart';
import '../../providers/objective_provider.dart';
import '../../shared/widgets/app_card.dart';

/// Profile tab: account summary, AUDIT-C baseline, records, preferences and
/// live status of every backend the app talks to.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final aud = context.read<AudProvider>();
      if (aud.profileData == null) aud.loadProfile();
      if (aud.auditCScore == null) aud.loadAuditCScore();
      context.read<ObjectiveProvider>().refreshStatus();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final aud = context.watch<AudProvider>();
    final chatbot = context.watch<ChatbotProvider>();
    final objective = context.watch<ObjectiveProvider>();
    final user = auth.currentUser;
    final profile = aud.profileData;
    final name = (profile?['name'] as String?)?.trim().isNotEmpty == true
        ? profile!['name'] as String
        : user?.name ?? 'Patient';
    final email = (profile?['email'] as String?) ?? user?.email ?? '';
    final score = aud.auditCScore;
    final timezone = profile?['monitoringTimezone'] as String?;

    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(title: const Text('Profile'), automaticallyImplyLeading: false),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          // ── Identity card ────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppTheme.heroGradient,
              borderRadius: BorderRadius.circular(24),
              boxShadow: AppTheme.softShadow,
            ),
            child: Row(children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: Colors.white.withValues(alpha: 0.2),
                child: Text(
                  name.isNotEmpty ? name[0].toUpperCase() : '?',
                  style: const TextStyle(fontSize: 24, color: Colors.white, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name,
                      style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: Colors.white)),
                  const SizedBox(height: 2),
                  Text(email, style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.85))),
                  if (timezone != null) ...[
                    const SizedBox(height: 8),
                    Row(children: [
                      Icon(Icons.public_rounded, size: 13, color: Colors.white.withValues(alpha: 0.8)),
                      const SizedBox(width: 4),
                      Text(timezone, style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.8))),
                    ]),
                  ],
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 16),

          // ── Baseline score ───────────────────────────────────────
          if (score != null) ...[
            AppCard(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                SizedBox(
                  width: 52,
                  height: 52,
                  child: Stack(alignment: Alignment.center, children: [
                    CircularProgressIndicator(
                      value: score / 12,
                      strokeWidth: 5,
                      backgroundColor: AppTheme.divider,
                      color: _scoreColor(score),
                    ),
                    Text('$score',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: _scoreColor(score))),
                  ]),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('AUDIT-C baseline',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
                    SizedBox(height: 2),
                    Text('Screening score out of 12, from your sign-up form',
                        style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 20),
          ],

          // ── My records ───────────────────────────────────────────
          const _Section('My records'),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(children: [
              _NavTile(
                icon: Icons.history_rounded,
                color: AppTheme.primary,
                title: 'Check-in history',
                subtitle: 'Past weekly questionnaires',
                onTap: () => context.push('/patient/checkins'),
              ),
              const Divider(height: 1, indent: 64),
              _NavTile(
                icon: Icons.insights_rounded,
                color: AppTheme.secondary,
                title: 'Monitoring summary',
                subtitle: 'Your current monitoring cycle',
                onTap: () => context.push('/aud/patient/monitoring'),
              ),
              const Divider(height: 1, indent: 64),
              _NavTile(
                icon: Icons.trending_up_rounded,
                color: AppTheme.accent,
                title: 'Progress',
                subtitle: 'Trends across check-ins',
                onTap: () => context.push('/aud/patient/progress'),
              ),
            ]),
          ),
          const SizedBox(height: 20),

          // ── Preferences ──────────────────────────────────────────
          const _Section('Preferences'),
          AppCard(
            padding: EdgeInsets.zero,
            child: _NavTile(
              icon: Icons.tune_rounded,
              color: AppTheme.primary,
              title: 'Profile & preferences',
              subtitle: 'Support content and monitoring settings',
              onTap: () => context.push('/patient/settings/profile'),
            ),
          ),
          const SizedBox(height: 20),

          // ── Connected services ───────────────────────────────────
          const _Section('Connected services'),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(children: [
              _StatusTile(
                icon: Icons.dns_rounded,
                title: 'Check-in server',
                subtitle: 'Accounts, AUDIT-C and weekly check-ins',
                online: profile != null,
              ),
              const Divider(height: 1, indent: 64),
              _StatusTile(
                icon: Icons.developer_board_rounded,
                title: 'Sensor server',
                subtitle: objective.status == null
                    ? 'Objective monitoring backend'
                    : objective.status!.deviceConnected
                        ? 'ESP32 wearable connected'
                        : 'Server online · wearable not connected',
                online: objective.status != null,
                onTap: () => context.go('/patient/sensors'),
              ),
              const Divider(height: 1, indent: 64),
              _StatusTile(
                icon: Icons.smart_toy_rounded,
                title: 'Support assistant',
                subtitle: chatbot.isUsingMock ? 'Offline mode (built-in responses)' : 'Connected to AI server',
                online: !chatbot.isUsingMock,
                offlineLabel: 'Offline',
                onTap: () => context.go('/patient/chat'),
              ),
            ]),
          ),
          const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.error,
                side: BorderSide(color: AppTheme.error.withValues(alpha: 0.4), width: 1.5),
              ),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Sign out'),
              onPressed: () async {
                await context.read<AudProvider>().signOut();
                if (context.mounted) await context.read<AuthProvider>().logout();
                if (context.mounted) context.go('/login');
              },
            ),
          ),
          const SizedBox(height: 16),
          const Center(
            child: Text('HealthMate · v1.0', style: TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
          ),
        ],
      ),
    );
  }

  Color _scoreColor(int score) {
    if (score <= 2) return AppTheme.success;
    if (score <= 4) return AppTheme.warning;
    if (score <= 7) return Colors.orange;
    return AppTheme.error;
  }
}

class _Section extends StatelessWidget {
  final String title;
  const _Section(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 10),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.textSecondary, letterSpacing: 0.8),
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _NavTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
      trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary),
      onTap: onTap,
    );
  }
}

class _StatusTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool online;
  final String offlineLabel;
  final VoidCallback? onTap;

  const _StatusTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.online,
    this.offlineLabel = 'Unreachable',
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = online ? AppTheme.success : AppTheme.warning;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      onTap: onTap,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: AppTheme.textSecondary, size: 20),
      ),
      title: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 6, height: 6, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 5),
          Text(online ? 'Online' : offlineLabel,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
        ]),
      ),
    );
  }
}
