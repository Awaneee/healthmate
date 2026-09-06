import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/aud_provider.dart';

class PatientShell extends StatelessWidget {
  final StatefulNavigationShell shell;
  const PatientShell({super.key, required this.shell});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        title: Row(children: [
          Container(
            width: 28, height: 28,
            decoration: BoxDecoration(color: AppTheme.primary, borderRadius: BorderRadius.circular(8)),
            child: const Icon(Icons.favorite_rounded, color: Colors.white, size: 16),
          ),
          const SizedBox(width: 8),
          const Text('HealthMate', style: TextStyle(fontWeight: FontWeight.w800)),
        ]),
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
              Text('Recovery Programme', style: TextStyle(color: Colors.white70, fontSize: 13)),
            ]),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Text('AUD Programme', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.textSecondary, letterSpacing: 0.8)),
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
            leading: const Icon(Icons.trending_up_rounded),
            title: const Text('Progress'),
            onTap: () { Navigator.pop(context); context.push('/aud/patient/progress'); },
          ),
          ListTile(
            leading: const Icon(Icons.support_rounded),
            title: const Text('Support Resources'),
            onTap: () { Navigator.pop(context); context.push('/aud/patient/support'); },
          ),
        ]),
      ),
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.sensors_outlined), selectedIcon: Icon(Icons.sensors_rounded), label: 'Sensors'),
          NavigationDestination(icon: Icon(Icons.check_circle_outline_rounded), selectedIcon: Icon(Icons.check_circle_rounded), label: 'Check-ins'),
          NavigationDestination(icon: Icon(Icons.chat_bubble_outline_rounded), selectedIcon: Icon(Icons.chat_bubble_rounded), label: 'Chat'),
          NavigationDestination(icon: Icon(Icons.person_outline_rounded), selectedIcon: Icon(Icons.person_rounded), label: 'Profile'),
        ],
      ),
    );
  }
}
