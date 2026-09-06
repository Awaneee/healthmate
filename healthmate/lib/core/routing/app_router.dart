import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/aud_provider.dart';
import '../../features/splash/splash_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/signup_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/patient_dashboard/patient_shell.dart';
import '../../features/patient_dashboard/patient_dashboard_screen.dart';
import '../../features/eeg/eeg_list_screen.dart';
import '../../features/eeg/eeg_detail_screen.dart';
import '../../features/ecg/ecg_list_screen.dart';
import '../../features/ecg/ecg_detail_screen.dart';
import '../../features/recovery/recovery_screen.dart';
import '../../features/recovery/check_in_screen.dart';
import '../../features/chatbot/chatbot_screen.dart';
import '../../features/connectivity/connectivity_screen.dart';
import '../../features/graph_analysis/graph_analysis_screen.dart';
import '../../features/profile/patient_profile_screen.dart';
import '../../features/objective/objective_monitoring_screen.dart';
import '../../features/doctor_dashboard/doctor_shell.dart';
import '../../features/doctor_dashboard/doctor_dashboard_screen.dart';
import '../../features/doctor_dashboard/doctor_patient_detail_screen.dart';
import '../../features/profile/doctor_profile_screen.dart';
import '../../features/aud/patient/aud_patient_shell.dart';
import '../../features/aud/patient/aud_home_screen.dart';
import '../../features/aud/patient/aud_checkin_history_screen.dart';
import '../../features/aud/patient/aud_checkin_detail_screen.dart';
import '../../features/aud/patient/aud_checkin_form_screen.dart';
import '../../features/aud/patient/aud_monitoring_screen.dart';
import '../../features/aud/patient/aud_support_screen.dart';
import '../../features/aud/patient/aud_progress_screen.dart';
import '../../features/aud/patient/aud_profile_screen.dart';
import '../../features/aud/patient/aud_safety_screen.dart';
import '../../features/aud/patient/aud_schedule_screen.dart';
import '../../features/aud/clinician/aud_clinician_screen.dart';
import '../../features/aud/clinician/aud_clinician_patient_detail_screen.dart';

final _rootKey = GlobalKey<NavigatorState>();
final _patientShellKey = GlobalKey<NavigatorState>();
final _doctorShellKey = GlobalKey<NavigatorState>();

GoRouter createRouter(BuildContext context) {
  final authProvider = Provider.of<AuthProvider>(context, listen: false);
  final audProvider = Provider.of<AudProvider>(context, listen: false);

  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: '/splash',
    redirect: (context, state) {
      final loggedIn = authProvider.isLoggedIn;
      final path = state.uri.path;
      final onSplash = path == '/splash';
      final onLogin = path == '/login';
      final onSignUp = path == '/signup';
      final onOnboarding = path == '/onboarding';

      if (onSplash || onLogin || onSignUp || onOnboarding) return null;
      if (!loggedIn) return '/login';

      if ((path.startsWith('/aud/patient') || path.startsWith('/aud/clinician')) &&
          audProvider.session == null) {
        return '/login';
      }

      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _s) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, _s) => const LoginScreen()),
      GoRoute(path: '/signup', builder: (_, _s) => const SignUpScreen()),
      GoRoute(path: '/onboarding', builder: (_, _s) => const OnboardingScreen()),

      // Patient shell with bottom nav
      StatefulShellRoute.indexedStack(
        parentNavigatorKey: _rootKey,
        builder: (context, state, shell) => PatientShell(shell: shell),
        branches: [
          StatefulShellBranch(
            navigatorKey: _patientShellKey,
            routes: [
              GoRoute(
                path: '/patient/home',
                builder: (_, _s) => const PatientDashboardScreen(),
                routes: [
                  GoRoute(path: 'chatbot', builder: (_, _s) => const ChatbotScreen()),
                ],
              ),
            ],
          ),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/patient/health',
              builder: (_, _s) => const EEGListScreen(),
              routes: [
                GoRoute(path: 'eeg/:id', builder: (_, state) => EEGDetailScreen(recordId: state.pathParameters['id']!)),
                GoRoute(path: 'ecg', builder: (_, _s) => const ECGListScreen()),
                GoRoute(path: 'ecg/:id', builder: (_, state) => ECGDetailScreen(recordId: state.pathParameters['id']!)),
                GoRoute(path: 'sensors', builder: (_, _s) => const ObjectiveMonitoringScreen()),
                GoRoute(path: 'connectivity', builder: (_, _s) => const ConnectivityScreen()),
                GoRoute(path: 'objective', builder: (_, _s) => const ObjectiveMonitoringScreen()),
                GoRoute(path: 'graph', builder: (_, _s) => const GraphAnalysisScreen()),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/patient/recovery',
              builder: (_, _s) => const RecoveryScreen(),
              routes: [
                GoRoute(path: 'checkin', builder: (_, _s) => const CheckInScreen()),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/patient/support', builder: (_, _s) => const ChatbotScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/patient/profile', builder: (_, _s) => const PatientProfileScreen()),
          ]),
        ],
      ),

      // AUD patient shell (bottom nav)
      // Tabs: Home | Check-ins | Chat | Progress | Profile
      // Drawer: AUD Monitoring, Safety, Schedule, Support Resources, Live Sensors
      StatefulShellRoute.indexedStack(
        parentNavigatorKey: _rootKey,
        builder: (context, state, shell) => AudPatientShell(shell: shell, selectedIndex: shell.currentIndex),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/aud/patient/home', builder: (_, _s) => const AudHomeScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/aud/patient/checkin/history',
              builder: (_, _s) => const AudCheckInHistoryScreen(),
            ),
          ]),
          // Chat tab — SmartChatbotService (LangGraph → mock fallback)
          StatefulShellBranch(routes: [
            GoRoute(path: '/aud/patient/chat', builder: (_, _s) => const ChatbotScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/aud/patient/progress', builder: (_, _s) => const AudProgressScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/aud/patient/profile', builder: (_, _s) => const AudProfileScreen()),
          ]),
        ],
      ),

      // AUD patient overlay routes (pushed above the shell on the root navigator)
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: '/aud/patient/checkin/form',
        builder: (_, state) {
          final data = state.extra as Map<String, dynamic>;
          return AudCheckInFormScreen(checkInState: data);
        },
      ),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: '/aud/patient/checkin/:assessmentId',
        builder: (_, state) => AudCheckInDetailScreen(assessmentId: state.pathParameters['assessmentId']!),
      ),
      GoRoute(parentNavigatorKey: _rootKey, path: '/aud/patient/monitoring', builder: (_, _s) => const AudMonitoringScreen()),
      GoRoute(parentNavigatorKey: _rootKey, path: '/aud/patient/safety', builder: (_, _s) => const AudSafetyScreen()),
      GoRoute(parentNavigatorKey: _rootKey, path: '/aud/patient/schedule', builder: (_, _s) => const AudScheduleScreen()),
      GoRoute(parentNavigatorKey: _rootKey, path: '/aud/patient/support', builder: (_, _s) => const AudSupportScreen()),

      // AUD clinician
      GoRoute(parentNavigatorKey: _rootKey, path: '/aud/clinician', builder: (_, _s) => const AudClinicianScreen()),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: '/aud/clinician/patients/:patientId',
        builder: (_, state) => AudClinicianPatientDetailScreen(patientId: state.pathParameters['patientId']!),
      ),

      // Doctor shell
      StatefulShellRoute.indexedStack(
        parentNavigatorKey: _rootKey,
        builder: (context, state, shell) => DoctorShell(shell: shell),
        branches: [
          StatefulShellBranch(
            navigatorKey: _doctorShellKey,
            routes: [
              GoRoute(
                path: '/doctor/home',
                builder: (_, _s) => const DoctorDashboardScreen(),
                routes: [
                  GoRoute(
                    path: 'patient/:id',
                    builder: (_, state) => DoctorPatientDetailScreen(patientId: state.pathParameters['id']!),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(routes: [
            GoRoute(path: '/doctor/profile', builder: (_, _s) => const DoctorProfileScreen()),
          ]),
        ],
      ),
    ],
  );
}
