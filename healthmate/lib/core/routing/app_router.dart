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
import '../../features/eeg/eeg_list_screen.dart';
import '../../features/eeg/eeg_detail_screen.dart';
import '../../features/ecg/ecg_list_screen.dart';
import '../../features/ecg/ecg_detail_screen.dart';
import '../../features/chatbot/chatbot_screen.dart';
import '../../features/objective/objective_monitoring_screen.dart';
import '../../features/objective/objective_replay_screen.dart';
import '../../features/patient_monitor/patient_monitor_screen.dart';
import '../../providers/patient_stream_provider.dart' show PatientStreamConfig;
import '../../features/doctor_dashboard/doctor_shell.dart';
import '../../features/doctor_dashboard/doctor_dashboard_screen.dart';
import '../../features/doctor_dashboard/doctor_patient_detail_screen.dart';
import '../../features/profile/doctor_profile_screen.dart';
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
import '../../features/settings/settings_screen.dart';
import '../../features/help/help_screen.dart';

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
      final publicPaths = ['/splash', '/login', '/signup', '/onboarding'];
      if (publicPaths.any((p) => path == p)) return null;
      if (!loggedIn) return '/login';

      // All protected routes require being logged in (already checked above)
      // audProvider.session loads asynchronously — don't gate on it here or
      // clinicians get bounced to /login while their session is still fetching.

      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _s) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, _s) => const LoginScreen()),
      GoRoute(path: '/signup', builder: (_, _s) => const SignUpScreen()),
      GoRoute(path: '/onboarding', builder: (_, _s) => const OnboardingScreen()),

      // ── Unified patient shell ─────────────────────────────────────────
      // Tabs: Home | Device | Chat | Help | Profile
      StatefulShellRoute.indexedStack(
        parentNavigatorKey: _rootKey,
        builder: (context, state, shell) => PatientShell(shell: shell),
        branches: [
          // Tab 0 — Home (AUD dashboard + weekly check-in questionnaire)
          StatefulShellBranch(
            navigatorKey: _patientShellKey,
            routes: [
              GoRoute(
                path: '/patient/home',
                builder: (_, _s) => const AudHomeScreen(),
              ),
            ],
          ),
          // Tab 1 — Device (live ESP32 / objective monitoring), or the patient
          // Today/Trends monitor fed by the prepared fixture stream.
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/patient/sensors',
              builder: (_, _s) => PatientStreamConfig.fixtureMode
                  ? const PatientMonitorScreen()
                  : const ObjectiveMonitoringScreen(),
              routes: [
                GoRoute(path: 'eeg', builder: (_, _s) => const EEGListScreen()),
                GoRoute(path: 'eeg/:id', builder: (_, state) => EEGDetailScreen(recordId: state.pathParameters['id']!)),
                GoRoute(path: 'ecg', builder: (_, _s) => const ECGListScreen()),
                GoRoute(path: 'ecg/:id', builder: (_, state) => ECGDetailScreen(recordId: state.pathParameters['id']!)),
              ],
            ),
          ]),
          // Tab 2 — Chat (SmartChatbotService: LangGraph → offline fallback)
          StatefulShellBranch(routes: [
            GoRoute(path: '/patient/chat', builder: (_, _s) => const ChatbotScreen()),
          ]),
          // Tab 3 — Help (crisis lines, safety plan, resources, FAQ)
          StatefulShellBranch(routes: [
            GoRoute(path: '/patient/help', builder: (_, _s) => const HelpScreen()),
          ]),
          // Tab 4 — Profile (account, preferences, history, system status)
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/patient/settings',
              builder: (_, _s) => const SettingsScreen(),
              routes: [
                GoRoute(
                  path: 'profile',
                  parentNavigatorKey: _rootKey,
                  builder: (_, _s) => const AudProfileScreen(),
                ),
              ],
            ),
          ]),
        ],
      ),

      // ── AUD overlay routes (pushed above shell on root navigator) ──────
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: '/patient/checkins',
        builder: (_, _s) => const AudCheckInHistoryScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: '/patient/checkin/form',
        builder: (_, state) {
          final data = state.extra as Map<String, dynamic>;
          return AudCheckInFormScreen(checkInState: data);
        },
      ),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: '/patient/checkin/:assessmentId',
        builder: (_, state) => AudCheckInDetailScreen(assessmentId: state.pathParameters['assessmentId']!),
      ),
      // Original hardware screen, reachable from the fixture-mode Monitor tab.
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: '/patient/device',
        builder: (_, _s) => const ObjectiveMonitoringScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: '/objective/replay/:sessionId',
        builder: (_, state) => ObjectiveReplayScreen(sessionId: state.pathParameters['sessionId']!),
      ),
      GoRoute(parentNavigatorKey: _rootKey, path: '/aud/patient/monitoring', builder: (_, _s) => const AudMonitoringScreen()),
      GoRoute(parentNavigatorKey: _rootKey, path: '/aud/patient/safety', builder: (_, _s) => const AudSafetyScreen()),
      GoRoute(parentNavigatorKey: _rootKey, path: '/aud/patient/schedule', builder: (_, _s) => const AudScheduleScreen()),
      GoRoute(parentNavigatorKey: _rootKey, path: '/aud/patient/progress', builder: (_, _s) => const AudProgressScreen()),
      GoRoute(parentNavigatorKey: _rootKey, path: '/aud/patient/support', builder: (_, _s) => const AudSupportScreen()),
      GoRoute(parentNavigatorKey: _rootKey, path: '/patient/profile', builder: (_, _s) => const AudProfileScreen()),

      // ── AUD clinician ─────────────────────────────────────────────────
      GoRoute(parentNavigatorKey: _rootKey, path: '/aud/clinician', builder: (_, _s) => const AudClinicianScreen()),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: '/aud/clinician/patients/:patientId',
        builder: (_, state) => AudClinicianPatientDetailScreen(patientId: state.pathParameters['patientId']!),
      ),

      // ── Doctor shell ──────────────────────────────────────────────────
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
