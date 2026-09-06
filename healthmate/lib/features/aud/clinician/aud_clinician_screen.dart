import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/aud_provider.dart';
import 'aud_clinician_overview_screen.dart';
import 'aud_clinician_patients_screen.dart';
import 'aud_clinician_engagement_screen.dart';
import 'aud_clinician_safety_screen.dart';
import 'aud_clinician_review_queue_screen.dart';

class AudClinicianScreen extends StatefulWidget {
  const AudClinicianScreen({super.key});

  @override
  State<AudClinicianScreen> createState() => _AudClinicianScreenState();
}

class _AudClinicianScreenState extends State<AudClinicianScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  static const _tabLabels = ['Overview', 'Patients', 'Engagement', 'Safety', 'Queue'];
  static const _tabIcons = [
    Icons.dashboard_rounded,
    Icons.group_rounded,
    Icons.notifications_active_rounded,
    Icons.shield_rounded,
    Icons.rate_review_rounded,
  ];

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        title: const Text('Clinician Dashboard'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Back to dashboard',
          onPressed: () => context.go('/patient/home'),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Sign out',
            onPressed: () async {
              await context.read<AudProvider>().signOut();
              if (context.mounted) context.go('/login');
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          tabs: List.generate(5, (i) => Tab(
            icon: Icon(_tabIcons[i], size: 18),
            text: _tabLabels[i],
          )),
          labelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          isScrollable: true,
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: const [
          AudClinicianOverviewScreen(),
          AudClinicianPatientsScreen(),
          AudClinicianEngagementScreen(),
          AudClinicianSafetyScreen(),
          AudClinicianReviewQueueScreen(),
        ],
      ),
    );
  }
}
