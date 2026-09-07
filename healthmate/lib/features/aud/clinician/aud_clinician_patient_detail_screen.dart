import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../services/aud_api_client.dart';
import '../../../shared/widgets/app_card.dart';

class AudClinicianPatientDetailScreen extends StatefulWidget {
  final String patientId;
  const AudClinicianPatientDetailScreen({super.key, required this.patientId});

  @override
  State<AudClinicianPatientDetailScreen> createState() => _AudClinicianPatientDetailScreenState();
}

class _AudClinicianPatientDetailScreenState extends State<AudClinicianPatientDetailScreen> {
  Map<String, dynamic>? _detail;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    final client = context.read<AudApiClient>();
    final data = await client.get('/api/v1/clinician/patients/${widget.patientId}/detail');
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (data == null) {
        _error = 'Failed to load patient detail.';
      } else {
        _detail = data;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // ClinicianPatientDetailResponseSchema: { patientName, monitoring, engagement, safety, trajectories, timeline }
    final name = _detail?['patientName']?.toString() ?? 'Patient';
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(title: Text(name), leading: const BackButton()),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.error_outline_rounded, color: AppTheme.error, size: 48),
          const SizedBox(height: 12),
          Text(_error!, style: const TextStyle(color: AppTheme.textSecondary)),
          const SizedBox(height: 20),
          ElevatedButton(onPressed: _load, child: const Text('Retry')),
        ]),
      );
    }
    final data = _detail!;
    final name = data['patientName']?.toString() ?? '';
    final engagement = data['engagement'] as Map<String, dynamic>? ?? {};
    final safety = data['safety'] as Map<String, dynamic>? ?? {};
    final timeline = (data['timeline'] as List<dynamic>?)
            ?.map((e) => e as Map<String, dynamic>)
            .toList() ??
        [];

    final engagementState = engagement['engagementState']?.toString() ?? '';
    final daysOverdue = engagement['daysOverdue'] as int? ?? 0;
    final activeCaseCount = safety['activeCaseCount'] as int? ?? 0;
    final highestSeverity = safety['highestSeverity']?.toString();

    final assessments = timeline.where((t) => t['type']?.toString() == 'ASSESSMENT').toList();

    return RefreshIndicator(
      onRefresh: _load,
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
              const SizedBox(height: 10),
              Text(name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
              const SizedBox(height: 8),
              Row(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
                if (engagementState.isNotEmpty)
                  _chip(engagementState, engagementState.contains('DISENGAG') ? AppTheme.error : AppTheme.success),
                if (highestSeverity != null) ...[
                  const SizedBox(width: 8),
                  _chip(highestSeverity, AppTheme.error),
                ],
              ]),
            ]),
          ),
          const SizedBox(height: 20),
          AppCard(
            child: Column(children: [
              _infoRow('Days Overdue', '$daysOverdue'),
              const Divider(height: 24),
              _infoRow('Active Safety Cases', '$activeCaseCount'),
            ]),
          ),
          const SizedBox(height: 20),
          const Text('Recent Assessments', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
          const SizedBox(height: 10),
          if (assessments.isEmpty)
            const AppCard(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text('No recent assessments', style: TextStyle(color: AppTheme.textSecondary)),
                ),
              ),
            )
          else
            ...assessments.map((a) {
              final title = a['title']?.toString() ?? 'Assessment';
              final status = a['status']?.toString() ?? '';
              final occurredAt = a['occurredAt']?.toString();
              final isComplete = status == 'COMPLETE';
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppCard(
                  child: Row(children: [
                    Icon(
                      isComplete ? Icons.check_circle_rounded : Icons.pending_rounded,
                      color: isComplete ? AppTheme.success : AppTheme.warning,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500,
                            color: isComplete ? AppTheme.success : AppTheme.warning)),
                        if (occurredAt != null)
                          Text('Submitted: ${_formatDate(occurredAt)}',
                              style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
                      ]),
                    ),
                  ]),
                ),
              );
            }),
        ]),
      ),
    );
  }

  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
    } catch (_) {
      return iso;
    }
  }

  Widget _chip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
      child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
    );
  }

  Widget _infoRow(String label, String value) {
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
      Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppTheme.textPrimary)),
    ]);
  }
}
