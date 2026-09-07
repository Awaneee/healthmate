import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../services/aud_api_client.dart';
import '../../../shared/widgets/app_card.dart';

class AudCheckInDetailScreen extends StatefulWidget {
  final String assessmentId;

  const AudCheckInDetailScreen({super.key, required this.assessmentId});

  @override
  State<AudCheckInDetailScreen> createState() => _AudCheckInDetailScreenState();
}

class _AudCheckInDetailScreenState extends State<AudCheckInDetailScreen> {
  Map<String, dynamic>? _data;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final client = context.read<AudApiClient>();
    final data = await client.get('/api/v1/patient/assessments/${widget.assessmentId}');
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (data == null) {
        _error = 'Failed to load assessment.';
      } else {
        _data = data;
      }
    });
  }

  Future<void> _startCorrection() async {
    final client = context.read<AudApiClient>();
    final result = await client.post(
      '/api/v1/patient/assessments/${widget.assessmentId}/corrections',
      {},
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result != null ? 'Correction started' : 'Failed to start correction'),
        backgroundColor: result != null ? AppTheme.success : AppTheme.error,
      ),
    );
    if (result != null) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(title: const Text('Assessment Detail'), leading: const BackButton()),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, color: AppTheme.error, size: 48),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.textSecondary)),
              const SizedBox(height: 20),
              ElevatedButton(onPressed: _load, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }
    if (_data == null) return const SizedBox();

    // CheckInAssessmentDetailSchema: authoritativeRevision holds answers, priorRevisions holds history
    final authRevision = _data!['authoritativeRevision'] as Map<String, dynamic>?;
    final correctionAvailable = authRevision != null;
    final revisions = _data!['priorRevisions'] as List<dynamic>? ?? [];
    // answers is a map {U1: bool, R1: int, ...} — convert to list for display
    final answersMap = authRevision?['answers'] as Map<String, dynamic>? ?? {};
    final responses = answersMap.entries.map((e) => {'itemKey': e.key, 'value': e.value}).toList();
    final status = authRevision?['completionStatus'] as String? ?? '';

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _buildStatusHeader(status, correctionAvailable),
        const SizedBox(height: 20),
        if (responses.isNotEmpty) ...[
          const Text('Responses', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
          const SizedBox(height: 12),
          ...responses.map((r) => _buildResponseItem(r as Map<String, dynamic>)),
          const SizedBox(height: 20),
        ],
        if (revisions.isNotEmpty) ...[
          const Text('Revisions', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
          const SizedBox(height: 12),
          ...revisions.asMap().entries.map((e) => _buildRevisionItem(e.key + 1, e.value as Map<String, dynamic>)),
        ],
        if (correctionAvailable) ...[
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _startCorrection,
            icon: const Icon(Icons.edit_rounded),
            label: const Text('Start Correction'),
          ),
        ],
      ],
    );
  }

  Widget _buildStatusHeader(String status, bool correctionAvailable) {
    final color = _statusColor(status);
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
          child: Icon(_statusIcon(status), color: color, size: 24),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Status', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
          Text(status, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: color)),
        ])),
        if (correctionAvailable)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppTheme.warning.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text('Correction Available', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.warning)),
          ),
      ]),
    );
  }

  Widget _buildResponseItem(Map<String, dynamic> r) {
    final key = r['itemKey'] as String? ?? r['key'] as String? ?? '';
    final value = r['value']?.toString() ?? '—';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(children: [
          Expanded(child: Text(key, style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary))),
          const SizedBox(width: 12),
          Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
        ]),
      ),
    );
  }

  Widget _buildRevisionItem(int index, Map<String, dynamic> rev) {
    final submittedAt = rev['submittedAt'] as String? ?? rev['createdAt'] as String? ?? '';
    final items = rev['items'] as List<dynamic>? ?? rev['responses'] as List<dynamic>? ?? [];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text('Revision $index', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.primary)),
            ),
            const Spacer(),
            if (submittedAt.isNotEmpty)
              Text(_formatDate(submittedAt), style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
          ]),
          if (items.isNotEmpty) ...[
            const SizedBox(height: 10),
            ...items.take(5).map((item) {
              final m = item as Map<String, dynamic>;
              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(children: [
                  Expanded(child: Text(m['itemKey']?.toString() ?? m['key']?.toString() ?? '', style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary))),
                  Text(m['value']?.toString() ?? '—', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
                ]),
              );
            }),
          ],
        ]),
      ),
    );
  }

  Color _statusColor(String status) {
    final s = status.toLowerCase();
    if (s.contains('complete') || s.contains('submitted')) return AppTheme.success;
    if (s.contains('draft') || s.contains('partial')) return AppTheme.warning;
    if (s.contains('miss') || s.contains('overdue')) return AppTheme.error;
    return AppTheme.primary;
  }

  IconData _statusIcon(String status) {
    final s = status.toLowerCase();
    if (s.contains('complete') || s.contains('submitted')) return Icons.check_circle_rounded;
    if (s.contains('draft')) return Icons.edit_note_rounded;
    if (s.contains('miss') || s.contains('overdue')) return Icons.cancel_outlined;
    return Icons.assignment_rounded;
  }

  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso);
      const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
    } catch (_) {
      return iso;
    }
  }
}
