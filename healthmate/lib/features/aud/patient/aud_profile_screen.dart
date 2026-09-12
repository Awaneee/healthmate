import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/aud_provider.dart';
import '../../../services/aud_api_client.dart';
import '../../../shared/widgets/app_card.dart';

class AudProfileScreen extends StatefulWidget {
  const AudProfileScreen({super.key});

  @override
  State<AudProfileScreen> createState() => _AudProfileScreenState();
}

class _AudProfileScreenState extends State<AudProfileScreen> {
  bool _editingSaving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AudProvider>().loadProfile();
    });
  }

  Future<void> _showEditPreferences(Map<String, dynamic> current) async {
    final prefs = current['preferences'] as Map<String, dynamic>? ?? {};
    String mutual = prefs['mutualHelpPreference']?.toString() ?? 'UNSURE';
    String spiritual = prefs['spiritualContentPreference']?.toString() ?? 'UNSURE';

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(builder: (ctx, setS) {
          return AlertDialog(
            title: const Text('Edit Preferences'),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              const Align(alignment: Alignment.centerLeft, child: Text('Mutual Help', style: TextStyle(fontSize: 13, color: AppTheme.textSecondary))),
              DropdownButtonFormField<String>(
                value: mutual,
                items: const [
                  DropdownMenuItem(value: 'NONE', child: Text('None')),
                  DropdownMenuItem(value: 'AA_12_STEP', child: Text('AA / 12-step')),
                  DropdownMenuItem(value: 'ALTERNATIVE', child: Text('Alternative')),
                  DropdownMenuItem(value: 'UNSURE', child: Text('Unsure')),
                  DropdownMenuItem(value: 'PREFER_NOT_TO_SAY', child: Text('Prefer not to say')),
                ],
                onChanged: (v) => setS(() => mutual = v ?? mutual),
              ),
              const SizedBox(height: 16),
              const Align(alignment: Alignment.centerLeft, child: Text('Spiritual Content', style: TextStyle(fontSize: 13, color: AppTheme.textSecondary))),
              DropdownButtonFormField<String>(
                value: spiritual,
                items: const [
                  DropdownMenuItem(value: 'ALLOW', child: Text('Allow')),
                  DropdownMenuItem(value: 'DO_NOT_ALLOW', child: Text('Do not allow')),
                  DropdownMenuItem(value: 'UNSURE', child: Text('Unsure')),
                ],
                onChanged: (v) => setS(() => spiritual = v ?? spiritual),
              ),
            ]),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, {'mutualHelpPreference': mutual, 'spiritualContentPreference': spiritual}),
                child: const Text('Save'),
              ),
            ],
          );
        });
      },
    );

    if (result == null || !mounted) return;
    setState(() => _editingSaving = true);
    final prefs2 = current['preferences'] as Map<String, dynamic>? ?? {};
    final expectedVersion = prefs2['version'] as int? ?? 1;
    final updated = await AudApiClient().post('/api/v1/patient/profile/preferences', {
      'mutualHelpPreference': result['mutualHelpPreference'],
      'spiritualContentPreference': result['spiritualContentPreference'],
      'expectedVersion': expectedVersion,
    });
    if (!mounted) return;
    setState(() => _editingSaving = false);
    if (updated != null) {
      await context.read<AudProvider>().loadProfile();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Preferences updated.'), backgroundColor: AppTheme.success),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to update preferences.'), backgroundColor: AppTheme.error),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AudProvider>();
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(title: const Text('My Profile')),
      body: _buildBody(provider),
    );
  }

  Widget _buildBody(AudProvider provider) {
    if (provider.isLoading && provider.profileData == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.error != null && provider.profileData == null) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.error_outline_rounded, color: AppTheme.error, size: 48),
          const SizedBox(height: 12),
          Text(provider.error!, style: const TextStyle(color: AppTheme.textSecondary)),
          const SizedBox(height: 20),
          ElevatedButton(onPressed: () => context.read<AudProvider>().loadProfile(), child: const Text('Retry')),
        ]),
      );
    }
    final data = provider.profileData;
    if (data == null) return const SizedBox.shrink();
    final name = data['name']?.toString() ?? '';
    final email = data['email']?.toString() ?? '';
    final accountState = data['accountState']?.toString() ?? '';
    final onboardingStatus = data['onboardingStatus']?.toString() ?? '';
    final timezone = data['monitoringTimezone']?.toString() ?? '';
    final prefs = data['preferences'] as Map<String, dynamic>? ?? {};

    return RefreshIndicator(
      onRefresh: () => context.read<AudProvider>().loadProfile(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(
            child: Column(children: [
              CircleAvatar(
                radius: 36,
                backgroundColor: AppTheme.primary.withValues(alpha: 0.12),
                child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?',
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: AppTheme.primary)),
              ),
              const SizedBox(height: 12),
              Text(name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
              const SizedBox(height: 4),
              Text(email, style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
              const SizedBox(height: 10),
              Row(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
                _chip(accountState, accountState == 'ACTIVE' ? AppTheme.success : AppTheme.warning),
                const SizedBox(width: 8),
                _chip(onboardingStatus, onboardingStatus == 'COMPLETE' ? AppTheme.success : AppTheme.warning),
              ]),
            ]),
          ),
          const SizedBox(height: 24),
          const Text('Account Details', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
          const SizedBox(height: 10),
          AppCard(
            child: Column(children: [
              _infoRow(Icons.language_rounded, 'Timezone', timezone),
              const Divider(height: 24),
              _infoRow(Icons.assignment_turned_in_rounded, 'Onboarding', onboardingStatus),
            ]),
          ),
          const SizedBox(height: 20),
          const Text('Preferences', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
          const SizedBox(height: 10),
          AppCard(
            child: Column(children: [
              _infoRow(Icons.group_rounded, 'Mutual Help', prefs['mutualHelpPreference']?.toString() ?? 'Not set'),
              const Divider(height: 24),
              _infoRow(Icons.self_improvement_rounded, 'Spiritual Content', prefs['spiritualContentPreference']?.toString() ?? 'Not set'),
            ]),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _editingSaving ? null : () => _showEditPreferences(data),
              icon: _editingSaving
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.edit_rounded),
              label: Text(_editingSaving ? 'Saving…' : 'Edit Preferences'),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _chip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
      child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(children: [
      Icon(icon, size: 18, color: AppTheme.textSecondary),
      const SizedBox(width: 10),
      Expanded(child: Text(label, style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary))),
      Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppTheme.textPrimary)),
    ]);
  }
}
