import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/aud_provider.dart';
import '../../../shared/widgets/app_card.dart';

class AudMonitoringScreen extends StatefulWidget {
  const AudMonitoringScreen({super.key});

  @override
  State<AudMonitoringScreen> createState() => _AudMonitoringScreenState();
}

class _AudMonitoringScreenState extends State<AudMonitoringScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AudProvider>().loadMonitoring();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AudProvider>();
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(title: const Text('Monitoring'), leading: const BackButton()),
      body: _buildBody(provider),
    );
  }

  Widget _buildBody(AudProvider provider) {
    if (provider.isLoading) return const Center(child: CircularProgressIndicator());
    if (provider.error != null && provider.monitoringData == null) {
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
              ElevatedButton(onPressed: () => context.read<AudProvider>().loadMonitoring(), child: const Text('Retry')),
            ],
          ),
        ),
      );
    }
    final data = provider.monitoringData;
    if (data == null || data.isEmpty) {
      return const Center(child: Text('No monitoring data', style: TextStyle(color: AppTheme.textSecondary)));
    }
    return RefreshIndicator(
      onRefresh: () => context.read<AudProvider>().loadMonitoring(),
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: data.entries.map((e) => Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: _buildSection(e.key, e.value),
        )).toList(),
      ),
    );
  }

  Widget _buildSection(String key, dynamic value) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
          _formatKey(key),
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
        ),
        const SizedBox(height: 12),
        _renderValue(value),
      ]),
    );
  }

  Widget _renderValue(dynamic value) {
    if (value is Map<String, dynamic>) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: value.entries.map((e) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              flex: 2,
              child: Text(_formatKey(e.key), style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 3,
              child: Text(_stringify(e.value), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
            ),
          ]),
        )).toList(),
      );
    }
    if (value is List) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: value.asMap().entries.map((e) => Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 6,
              height: 6,
              margin: const EdgeInsets.only(top: 5, right: 8),
              decoration: const BoxDecoration(color: AppTheme.primary, shape: BoxShape.circle),
            ),
            Expanded(child: Text(_stringify(e.value), style: const TextStyle(fontSize: 13, color: AppTheme.textPrimary))),
          ]),
        )).toList(),
      );
    }
    return Text(_stringify(value), style: const TextStyle(fontSize: 14, color: AppTheme.textPrimary));
  }

  String _formatKey(String key) {
    return key.replaceAll(RegExp(r'([A-Z])'), ' \$1').replaceAll('_', ' ').trim().replaceFirstMapped(
      RegExp(r'^.'),
      (m) => m.group(0)!.toUpperCase(),
    );
  }

  String _stringify(dynamic v) {
    if (v == null) return '—';
    if (v is bool) return v ? 'Yes' : 'No';
    if (v is Map || v is List) return v.toString();
    return v.toString();
  }
}
