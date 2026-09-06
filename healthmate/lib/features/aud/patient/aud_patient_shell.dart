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
    (label: 'Home',      icon: Icons.home_rounded),
    (label: 'Check-ins', icon: Icons.check_circle_rounded),
    (label: 'Chat',      icon: Icons.chat_bubble_rounded),
    (label: 'Progress',  icon: Icons.trending_up_rounded),
    (label: 'Profile',   icon: Icons.person_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        title: const Text('HealthMate'),
        automaticallyImplyLeading: false,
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
              Icon(Icons.favorite_rounded, color: Colors.white, size: 40),
              SizedBox(height: 8),
              Text('HealthMate', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
            ]),
          ),
          ListTile(
            leading: const Icon(Icons.monitor_heart_rounded),
            title: const Text('AUD Monitoring'),
            onTap: () { Navigator.pop(context); context.push('/aud/patient/monitoring'); },
          ),
          ListTile(
            leading: const Icon(Icons.security_rounded),
            title: const Text('Safety Plan'),
            onTap: () { Navigator.pop(context); context.push('/aud/patient/safety'); },
          ),
          ListTile(
            leading: const Icon(Icons.calendar_month_rounded),
            title: const Text('Schedule'),
            onTap: () { Navigator.pop(context); context.push('/aud/patient/schedule'); },
          ),
          ListTile(
            leading: const Icon(Icons.support_rounded),
            title: const Text('Support Resources'),
            onTap: () { Navigator.pop(context); context.go('/aud/patient/support'); },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.sensors_rounded),
            title: const Text('Live Sensor Data'),
            subtitle: const Text('ESP32 / objective monitoring'),
            onTap: () { Navigator.pop(context); context.push('/patient/health/sensors'); },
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
