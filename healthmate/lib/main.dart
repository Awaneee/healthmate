import 'package:flutter/material.dart';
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

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final audClient = AudApiClient();
  await audClient.init();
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
          );
        },
      ),
    );
  }
}
