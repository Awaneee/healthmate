import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:provider/provider.dart';
import 'core/theme/app_theme.dart';
import 'core/routing/app_router.dart';
import 'providers/auth_provider.dart';
import 'providers/patient_provider.dart';
import 'providers/doctor_provider.dart';
import 'providers/chatbot_provider.dart';
import 'providers/aud_provider.dart';
import 'services/auth_service.dart' show BetterAuthService;
import 'services/chatbot_service.dart';
import 'services/aud_api_client.dart';
import 'repositories/mock/mock_patient_repository.dart';
import 'repositories/mock/mock_sensor_repository.dart';
import 'repositories/objective_repository.dart';
import 'providers/objective_provider.dart';
import 'providers/patient_stream_provider.dart';
import 'services/patient_stream/patient_stream_source.dart';
import 'features/patient_monitor/mock_live_tab.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final audClient = AudApiClient();
  await audClient.init();
  // Expose the semantics tree on web so the app is screen-reader and
  // browser-automation friendly.
  if (kIsWeb) SemanticsBinding.instance.ensureSemantics();
  runApp(HealthMateApp(audClient: audClient));
}

class HealthMateApp extends StatelessWidget {
  final AudApiClient audClient;

  const HealthMateApp({super.key, required this.audClient});

  @override
  Widget build(BuildContext context) {
    final mockPatientRepo = MockPatientRepository();
    final mockDoctorRepo = MockDoctorRepository();

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider(BetterAuthService(audClient))),
        ChangeNotifierProvider(create: (_) => PatientProvider(mockPatientRepo)),
        ChangeNotifierProvider(create: (_) => DoctorProvider(mockPatientRepo, mockDoctorRepo)),
        ChangeNotifierProvider(create: (_) => ChatbotProvider(SmartChatbotService())),
        Provider(create: (_) => MockSensorRepository()),
        ChangeNotifierProvider(
          create: (_) => ObjectiveProvider(ObjectiveRepository()),
        ),
        // Patient Today/Trends stream. Created lazily (only in fixture mode);
        // one shared clock and subscription for every screen.
        ChangeNotifierProvider(
          create: (_) => PatientStreamProvider(
            LocalFixtureStreamSource(),
            initialSpeed: PatientStreamConfig.initialSpeed,
            initialStartMin: PatientStreamConfig.initialStartMin,
          ),
        ),
        // Simulated two-node live signals for the Monitor → Live demo tab.
        ChangeNotifierProvider(create: (_) => MockLiveSignalsProvider()),
        Provider<AudApiClient>.value(value: audClient),
        ChangeNotifierProvider(create: (_) => AudProvider(audClient)),
      ],
      child: Builder(
        builder: (context) {
          final router = createRouter(context);
          return MaterialApp.router(
            title: 'HealthMate',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            routerConfig: router,
            builder: (context, child) => _AppFrame(child: child!),
          );
        },
      ),
    );
  }
}

/// Keeps the phone-first layout readable in wide browser/desktop windows.
class _AppFrame extends StatelessWidget {
  final Widget child;
  const _AppFrame({required this.child});

  static const double _maxWidth = 520;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width <= _maxWidth) return child;
    return ColoredBox(
      color: const Color(0xFFE9EBF3),
      child: Center(
        child: Container(
          width: _maxWidth,
          decoration: BoxDecoration(
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 40,
              ),
            ],
          ),
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(size: Size(_maxWidth, MediaQuery.sizeOf(context).height)),
            child: ClipRect(child: child),
          ),
        ),
      ),
    );
  }
}
