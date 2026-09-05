import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/aud_provider.dart';
import '../../../services/aud_api_client.dart';
import '../../../shared/widgets/app_card.dart';

class AudSupportScreen extends StatefulWidget {
  const AudSupportScreen({super.key});

  @override
  State<AudSupportScreen> createState() => _AudSupportScreenState();
}

class _AudSupportScreenState extends State<AudSupportScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AudProvider>().loadSupport();
    });
  }

  Future<void> _explore(Map<String, dynamic> item) async {
    final client = context.read<AudApiClient>();
    final resourceId = item['resourceId'] as String? ?? item['id'] as String? ?? '';
    final result = await client.post('/api/v1/patient/support/explore', {'resourceId': resourceId});
    if (!mounted) return;

    final detail = result ?? item;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        builder: (_, ctrl) => ListView(
          controller: ctrl,
          padding: const EdgeInsets.all(24),
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(color: AppTheme.divider, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            Text(
              detail['title']?.toString() ?? item['title']?.toString() ?? '',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
            ),
            const SizedBox(height: 16),
            ...detail.entries
                .where((e) => e.key != 'resourceId' && e.key != 'id')
                .map((e) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(_formatKey(e.key), style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary, fontWeight: FontWeight.w500)),
                        const SizedBox(height: 4),
                        Text(e.value?.toString() ?? '—', style: const TextStyle(fontSize: 14, color: AppTheme.textPrimary)),
                      ]),
                    )),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AudProvider>();
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(title: const Text('Support Resources')),
      body: _buildBody(provider),
    );
  }

  Widget _buildBody(AudProvider provider) {
    if (provider.isLoading) return const Center(child: CircularProgressIndicator());
    if (provider.error != null && provider.supportItems.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, color: AppTheme.error, size: 48),
              const SizedBox(height: 12),
              Text(provider.error!, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.textSecondary)),
              const SizedBox(height: 20),
              ElevatedButton(onPressed: () => context.read<AudProvider>().loadSupport(), child: const Text('Retry')),
            ],
          ),
        ),
      );
    }
    if (provider.supportItems.isEmpty) {
      return const Center(child: Text('No resources available', style: TextStyle(color: AppTheme.textSecondary)));
    }
    return RefreshIndicator(
      onRefresh: () => context.read<AudProvider>().loadSupport(),
      child: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: provider.supportItems.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, i) => _buildItem(provider.supportItems[i]),
      ),
    );
  }

  Widget _buildItem(Map<String, dynamic> item) {
    final title = item['title']?.toString() ?? '';
    final summary = item['summary']?.toString();
    return AppCard(
      onTap: () => _explore(item),
      padding: const EdgeInsets.all(16),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppTheme.secondary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.support_agent_rounded, color: AppTheme.secondary, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
          if (summary != null && summary.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(summary, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
          ],
        ])),
        const SizedBox(width: 8),
        const Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary),
      ]),
    );
  }

  String _formatKey(String key) {
    return key.replaceAll(RegExp(r'([A-Z])'), ' \$1').replaceAll('_', ' ').trim().replaceFirstMapped(
      RegExp(r'^.'),
      (m) => m.group(0)!.toUpperCase(),
    );
  }
}
