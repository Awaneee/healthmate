import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/app_card.dart';

/// General help hub: crisis support, programme tools, coping exercises, FAQ.
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(title: const Text('Help & Support'), automaticallyImplyLeading: false),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          const _CrisisCard(),
          const SizedBox(height: 24),
          const _Heading('Your programme'),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.55,
            children: [
              _ToolTile(
                icon: Icons.shield_rounded,
                color: AppTheme.error,
                title: 'Safety plan',
                subtitle: 'Status & next steps',
                onTap: () => context.push('/aud/patient/safety'),
              ),
              _ToolTile(
                icon: Icons.menu_book_rounded,
                color: AppTheme.secondary,
                title: 'Resources',
                subtitle: 'Guides for recovery',
                onTap: () => context.push('/aud/patient/support'),
              ),
              _ToolTile(
                icon: Icons.calendar_month_rounded,
                color: AppTheme.primary,
                title: 'Schedule',
                subtitle: 'Check-in calendar',
                onTap: () => context.push('/aud/patient/schedule'),
              ),
              _ToolTile(
                icon: Icons.trending_up_rounded,
                color: AppTheme.accent,
                title: 'Progress',
                subtitle: 'Trends over time',
                onTap: () => context.push('/aud/patient/progress'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AppCard(
            onTap: () => context.go('/patient/chat'),
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: AppTheme.heroGradient,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.forum_rounded, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Talk it through',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
                  SizedBox(height: 2),
                  Text('Chat with the HealthMate support assistant',
                      style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                ]),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary),
            ]),
          ),
          const SizedBox(height: 24),
          const _Heading('Quick coping tools'),
          const SizedBox(height: 12),
          const _CopingCard(
            icon: Icons.air_rounded,
            color: AppTheme.accent,
            title: 'Box breathing',
            duration: '2 min',
            steps: [
              'Breathe in through your nose for 4 seconds.',
              'Hold your breath for 4 seconds.',
              'Breathe out slowly for 4 seconds.',
              'Hold for 4 seconds, then repeat 4–6 times.',
            ],
          ),
          const SizedBox(height: 10),
          const _CopingCard(
            icon: Icons.waves_rounded,
            color: AppTheme.primary,
            title: 'Urge surfing',
            duration: '5 min',
            steps: [
              'Notice the craving without acting on it — name it: "I\'m having an urge."',
              'Locate where you feel it in your body and describe the sensation.',
              'Picture it as a wave: it rises, peaks and passes, usually within 20–30 minutes.',
              'Keep breathing slowly until the wave subsides.',
            ],
          ),
          const SizedBox(height: 10),
          const _CopingCard(
            icon: Icons.spa_rounded,
            color: AppTheme.secondary,
            title: '5-4-3-2-1 grounding',
            duration: '3 min',
            steps: [
              'Name 5 things you can see.',
              'Name 4 things you can touch.',
              'Name 3 things you can hear.',
              'Name 2 things you can smell.',
              'Name 1 thing you can taste.',
            ],
          ),
          const SizedBox(height: 24),
          const _Heading('Using HealthMate'),
          const SizedBox(height: 12),
          const _FaqCard(),
          const SizedBox(height: 20),
          Text(
            generalDisclaimer,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: AppTheme.textSecondary.withValues(alpha: 0.9), height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  final String text;
  const _Heading(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(text,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textPrimary));
  }
}

class _CrisisCard extends StatelessWidget {
  const _CrisisCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFDC2626), Color(0xFFB91C1C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: const Color(0xFFDC2626).withValues(alpha: 0.25), blurRadius: 20, offset: const Offset(0, 8)),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.emergency_rounded, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text('Need help right now?',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white)),
          ),
        ]),
        const SizedBox(height: 10),
        Text(emergencyDisclaimer,
            style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.92), height: 1.4)),
        const SizedBox(height: 14),
        const Wrap(spacing: 8, runSpacing: 8, children: [
          _HotlineChip(label: 'Emergency', number: '112 / 911'),
          _HotlineChip(label: 'Tele-MANAS (IN)', number: '14416'),
          _HotlineChip(label: 'SAMHSA (US)', number: '1-800-662-4357'),
        ]),
      ]),
    );
  }
}

class _HotlineChip extends StatelessWidget {
  final String label;
  final String number;
  const _HotlineChip({required this.label, required this.number});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.call_rounded, size: 14, color: AppTheme.error),
        const SizedBox(width: 6),
        Text('$label · ', style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
        Text(number, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
      ]),
    );
  }
}

class _ToolTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ToolTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: color, size: 20),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
          Text(subtitle, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
        ]),
      ]),
    );
  }
}

class _CopingCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String duration;
  final List<String> steps;

  const _CopingCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.duration,
    required this.steps,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          shape: const RoundedRectangleBorder(),
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color, size: 20),
          ),
          title: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
          subtitle: Text(duration, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
          children: [
            for (var i = 0; i < steps.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
                    child: Text('${i + 1}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(steps[i],
                        style: const TextStyle(fontSize: 13, color: AppTheme.textPrimary, height: 1.4)),
                  ),
                ]),
              ),
          ],
        ),
      ),
    );
  }
}

class _FaqCard extends StatelessWidget {
  const _FaqCard();

  static const _faqs = [
    (
      'What is the weekly check-in?',
      'A short questionnaire about your drinking over the past week. It opens on the Home tab each period and helps you and your care team see how things are going.',
    ),
    (
      'What was the AUDIT-C form?',
      'A 3-question, WHO-validated alcohol screening completed at sign-up. It sets your baseline score (0–12). It is a screening tool, not a diagnosis.',
    ),
    (
      'How do I connect the wearable device?',
      'Power on the HealthMate ESP32 sensor and keep it on the same network as the server. Open the Device tab and tap "Start monitoring" once it shows as connected to see live ECG, PPG, GSR, motion and temperature.',
    ),
    (
      'Is the chat assistant a doctor?',
      'No. The assistant offers coping support and can guide quick check-ins, but it is not a clinician. In an emergency, contact emergency services.',
    ),
    (
      'Who can see my data?',
      'Your responses are shared with your assigned care team to support your recovery. You can review your preferences in Profile.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: Column(children: [
          for (var i = 0; i < _faqs.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16),
            ExpansionTile(
              shape: const RoundedRectangleBorder(),
              tilePadding: const EdgeInsets.symmetric(horizontal: 16),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              title: Text(_faqs[i].$1,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
              children: [
                Text(_faqs[i].$2,
                    style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary, height: 1.5)),
              ],
            ),
          ],
        ]),
      ),
    );
  }
}
