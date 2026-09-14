import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/aud_provider.dart';
import '../../providers/chatbot_provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final aud = context.watch<AudProvider>();
    final chatbot = context.watch<ChatbotProvider>();
    final user = auth.currentUser;

    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        title: const Text('Settings'),
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          // Account section
          _SectionHeader('Account'),
          if (user != null)
            ListTile(
              leading: CircleAvatar(
                backgroundColor: AppTheme.primary.withValues(alpha: 0.12),
                child: Text(
                  user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
                  style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w700),
                ),
              ),
              title: Text(user.name, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(user.email, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
            ),

          // Profile & Preferences
          _SectionHeader('Preferences'),
          ListTile(
            leading: const Icon(Icons.person_outline_rounded, color: AppTheme.primary),
            title: const Text('Profile & Preferences'),
            subtitle: const Text('Edit monitoring preferences', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.push('/patient/settings/profile'),
          ),

          // System Status
          _SectionHeader('System Status'),
          ListTile(
            leading: Icon(
              chatbot.isUsingMock ? Icons.cloud_off_rounded : Icons.cloud_done_rounded,
              color: chatbot.isUsingMock ? Colors.orange : Colors.green,
            ),
            title: const Text('AI Chatbot'),
            subtitle: Text(
              chatbot.isUsingMock
                  ? 'Using offline fallback (LangGraph not reachable)'
                  : 'Connected to LangGraph AI',
              style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: chatbot.isUsingMock
                    ? Colors.orange.withValues(alpha: 0.12)
                    : Colors.green.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                chatbot.isUsingMock ? 'Offline' : 'Online',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: chatbot.isUsingMock ? Colors.orange : Colors.green,
                ),
              ),
            ),
          ),
          _EspStatusTile(aud: aud),

          // Backend
          _SectionHeader('Backend'),
          ListTile(
            leading: const Icon(Icons.dns_outlined, color: AppTheme.primary),
            title: const Text('Subjective Backend'),
            subtitle: const Text('localhost:3000', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
            trailing: const _OnlineDot(),
          ),
          ListTile(
            leading: const Icon(Icons.monitor_heart_outlined, color: AppTheme.primary),
            title: const Text('Objective Backend'),
            subtitle: const Text('localhost:8080', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
          ),

          // Sign out
          _SectionHeader('Account Actions'),
          ListTile(
            leading: const Icon(Icons.logout_rounded, color: AppTheme.error),
            title: const Text('Sign out', style: TextStyle(color: AppTheme.error)),
            onTap: () async {
              await context.read<AudProvider>().signOut();
              if (context.mounted) await context.read<AuthProvider>().logout();
              if (context.mounted) context.go('/login');
            },
          ),

          const SizedBox(height: 24),
          const Center(
            child: Text('HealthMate · Prototype Build',
                style: TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _EspStatusTile extends StatelessWidget {
  final AudProvider aud;
  const _EspStatusTile({required this.aud});

  @override
  Widget build(BuildContext context) {
    // Try to infer ESP32 status from objective provider if available
    return ListTile(
      leading: const Icon(Icons.developer_board_rounded, color: AppTheme.primary),
      title: const Text('ESP32 Hardware'),
      subtitle: const Text('Objective sensor module', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
      onTap: () => context.go('/patient/sensors'),
      trailing: const Icon(Icons.chevron_right_rounded),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppTheme.textSecondary,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _OnlineDot extends StatelessWidget {
  const _OnlineDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle),
    );
  }
}
