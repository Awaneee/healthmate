import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/aud_provider.dart';

class AudPatientShell extends StatelessWidget {
  final StatefulNavigationShell shell;
  final int selectedIndex;

  const AudPatientShell({super.key, required this.shell, required this.selectedIndex});

  static const _tabs = [
    (label: 'Home', icon: Icons.home_rounded, route: '/aud/patient/home'),
    (label: 'Check-ins', icon: Icons.check_circle_rounded, route: '/aud/patient/checkin/history'),
    (label: 'Progress', icon: Icons.trending_up_rounded, route: '/aud/patient/progress'),
    (label: 'Support', icon: Icons.support_rounded, route: '/aud/patient/support'),
    (label: 'Profile', icon: Icons.person_rounded, route: '/aud/patient/profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        title: const Text('HealthMate AUD'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Back to dashboard',
          onPressed: () => context.go('/patient/home'),
        ),
        actions: [
          Builder(
            builder: (ctx) => IconButton(
              icon: const Icon(Icons.menu_rounded),
              onPressed: () => Scaffold.of(ctx).openEndDrawer(),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Sign out',
            onPressed: () async {
              await context.read<AudProvider>().signOut();
              if (context.mounted) context.go('/login');
            },
          ),
        ],
      ),
      endDrawer: Drawer(
        child: ListView(padding: EdgeInsets.zero, children: [
          DrawerHeader(
            decoration: BoxDecoration(color: AppTheme.primary),
            child: const Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.end, children: [
              Icon(Icons.person_rounded, color: Colors.white, size: 40),
              SizedBox(height: 8),
              Text('More', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
            ]),
          ),
          ListTile(
            leading: const Icon(Icons.monitor_heart_rounded),
            title: const Text('Monitoring'),
            onTap: () { Navigator.pop(context); context.push('/aud/patient/monitoring'); },
          ),
          ListTile(
            leading: const Icon(Icons.security_rounded),
            title: const Text('Safety'),
            onTap: () { Navigator.pop(context); context.push('/aud/patient/safety'); },
          ),
          ListTile(
            leading: const Icon(Icons.calendar_month_rounded),
            title: const Text('Schedule'),
            onTap: () { Navigator.pop(context); context.push('/aud/patient/schedule'); },
          ),
        ]),
      ),
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (i) {
          if (i != selectedIndex) shell.goBranch(i);
        },
        destinations: _tabs.map((t) => NavigationDestination(
          icon: Icon(t.icon),
          label: t.label,
        )).toList(),
      ),
    );
  }
}
