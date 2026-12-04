import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/aud_provider.dart';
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

  Future<void> _openResource(Map<String, dynamic> item) async {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        maxChildSize: 0.92,
        builder: (_, ctrl) => ListView(
          controller: ctrl,
          padding: const EdgeInsets.all(24),
          children: [
            Center(
              child: Container(
                width: 40, height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(color: AppTheme.divider, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            if (item['tag'] != null)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.secondary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(item['tag'].toString(), style: const TextStyle(fontSize: 11, color: AppTheme.secondary, fontWeight: FontWeight.w600)),
              ),
            Text(
              item['title']?.toString() ?? '',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
            ),
            const SizedBox(height: 16),
            Text(
              item['bodyMarkdown']?.toString() ?? '—',
              style: const TextStyle(fontSize: 14, color: AppTheme.textPrimary, height: 1.6),
            ),
            if (item['duration'] != null) ...[
              const SizedBox(height: 20),
              Row(children: [
                const Icon(Icons.schedule_rounded, size: 14, color: AppTheme.textSecondary),
                const SizedBox(width: 4),
                Text('${item['duration']} min read', style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
              ]),
            ],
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

    final hasRealItems = provider.supportItems.isNotEmpty;

    return RefreshIndicator(
      onRefresh: () => context.read<AudProvider>().loadSupport(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
        children: [
          // Chat shortcut — always shown at top
          _buildChatBanner(),
          const SizedBox(height: 20),

          if (hasRealItems) ...[
            const _SectionHeader(title: 'Personalised Resources'),
            const SizedBox(height: 12),
            ...provider.supportItems.map((item) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _buildResourceCard(item, onTap: () => _openResource(item)),
                )),
            const SizedBox(height: 8),
          ] else ...[
            _buildNoContentBanner(),
            const SizedBox(height: 20),
          ],

          const _SectionHeader(title: 'Recovery Basics'),
          const SizedBox(height: 12),
          ..._staticResources.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildResourceCard(item, isStatic: true, onTap: () => _openResource(item)),
              )),
          const SizedBox(height: 20),
          _buildCrisisCard(),
        ],
      ),
    );
  }

  Widget _buildChatBanner() {
    return GestureDetector(
      onTap: () => context.go('/patient/chat'),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF4F46E5), Color(0xFF3730A3)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), shape: BoxShape.circle),
            child: const Icon(Icons.chat_bubble_rounded, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 14),
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Talk to Your Support AI', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
            SizedBox(height: 4),
            Text("Real-time support, available 24/7. Start a conversation now.", style: TextStyle(fontSize: 12, color: Colors.white70)),
          ])),
          const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white70, size: 16),
        ]),
      ),
    );
  }

  Widget _buildNoContentBanner() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.primary.withValues(alpha: 0.2)),
      ),
      child: const Row(children: [
        Icon(Icons.info_outline_rounded, color: AppTheme.primary, size: 20),
        SizedBox(width: 12),
        Expanded(
          child: Text(
            'Personalised resources become available after you complete your first weekly check-in.',
            style: TextStyle(fontSize: 13, color: AppTheme.textPrimary, height: 1.4),
          ),
        ),
      ]),
    );
  }

  Widget _buildResourceCard(Map<String, dynamic> item, {required VoidCallback onTap, bool isStatic = false}) {
    final title = item['title']?.toString() ?? '';
    final body = item['bodyMarkdown']?.toString() ?? '';
    final tag = item['tag']?.toString();
    final duration = item['duration'];

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: (isStatic ? AppTheme.recoveryColor : AppTheme.secondary).withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            isStatic ? Icons.menu_book_rounded : Icons.support_agent_rounded,
            color: isStatic ? AppTheme.recoveryColor : AppTheme.secondary,
            size: 20,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (tag != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(tag, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppTheme.secondary)),
            ),
          Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
          if (body.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              body.length > 90 ? '${body.substring(0, 90)}…' : body,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary, height: 1.4),
            ),
          ],
          if (duration != null) ...[
            const SizedBox(height: 6),
            Row(children: [
              const Icon(Icons.schedule_rounded, size: 12, color: AppTheme.textSecondary),
              const SizedBox(width: 3),
              Text('$duration min', style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
            ]),
          ],
        ])),
        const SizedBox(width: 8),
        const Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary),
      ]),
    );
  }

  Widget _buildCrisisCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.error.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.error.withValues(alpha: 0.25)),
      ),
      child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.phone_in_talk_rounded, color: AppTheme.error, size: 18),
          SizedBox(width: 8),
          Text('Crisis Support', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.error)),
        ]),
        SizedBox(height: 10),
        Text(
          'SAMHSA National Helpline\n1-800-662-4357 — Free & Confidential, 24/7',
          style: TextStyle(fontSize: 13, color: AppTheme.textPrimary, height: 1.5),
        ),
        SizedBox(height: 4),
        Text(
          'Crisis Text Line: Text HOME to 741741',
          style: TextStyle(fontSize: 13, color: AppTheme.textPrimary),
        ),
        SizedBox(height: 4),
        Text(
          'Emergency: 911',
          style: TextStyle(fontSize: 13, color: AppTheme.textPrimary),
        ),
      ]),
    );
  }

  static const List<Map<String, dynamic>> _staticResources = [
    {
      'title': 'Understanding Cravings',
      'tag': 'Coping Skills',
      'duration': 4,
      'bodyMarkdown':
          'Cravings are temporary surges of desire to use alcohol. They typically peak within 15–30 minutes and then fade on their own.\n\n'
          'When a craving hits:\n\n'
          '• Delay — tell yourself "not for the next 30 minutes"\n'
          '• Distract — do something with your hands or leave the situation\n'
          '• Deep breathe — slow, controlled breathing calms the nervous system\n'
          '• Discuss — call a support person or use the Support AI chat\n\n'
          'Remember: a craving is not a command. You can feel it without acting on it.',
    },
    {
      'title': 'Managing Stress Without Alcohol',
      'tag': 'Stress Relief',
      'duration': 5,
      'bodyMarkdown':
          'Stress is one of the most common triggers for relapse. Building healthy coping strategies is a core part of recovery.\n\n'
          '**Physical strategies:**\n'
          '• 10 minutes of walking or light exercise\n'
          '• Box breathing: inhale 4 counts, hold 4, exhale 4, hold 4\n'
          '• Cold water on your face and wrists\n\n'
          '**Mental strategies:**\n'
          '• Write down what is worrying you — externalising helps\n'
          '• Identify what you can and cannot control\n'
          '• Challenge catastrophic thoughts with realistic ones\n\n'
          'If stress feels overwhelming, reach out to a counsellor or use the Support AI.',
    },
    {
      'title': 'Building Your Support Network',
      'tag': 'Recovery Planning',
      'duration': 6,
      'bodyMarkdown':
          'Recovery rarely succeeds in isolation. A support network acts as a safety net on difficult days.\n\n'
          '**Who to include:**\n'
          '• A trusted family member or close friend who knows about your recovery\n'
          '• A sponsor or peer support person (AA, SMART Recovery, or similar)\n'
          '• A counsellor, therapist, or healthcare provider\n'
          '• Your recovery app — available 24/7 when others are not\n\n'
          '**How to ask for help:**\n'
          'Many people in recovery find it hard to ask for support. Try: "I am working on my recovery and having a difficult moment — could you check in on me today?"\n\n'
          'Letting people in builds trust and reduces shame.',
    },
    {
      'title': 'The HALT Check',
      'tag': 'Self-Awareness',
      'duration': 3,
      'bodyMarkdown':
          'HALT is a simple self-check used widely in addiction recovery. When you feel the urge to drink, ask yourself:\n\n'
          '**H — Hungry?** Low blood sugar can make cravings and irritability worse. Eat a balanced meal.\n\n'
          '**A — Angry?** Suppressed anger is a major relapse trigger. Acknowledge the feeling and find a constructive outlet.\n\n'
          '**L — Lonely?** Isolation increases vulnerability. Reach out to one person today.\n\n'
          '**T — Tired?** Sleep deprivation weakens decision-making. Prioritise rest.\n\n'
          'Addressing these basic needs often reduces the intensity of urges significantly.',
    },
  ];
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
    );
  }
}
