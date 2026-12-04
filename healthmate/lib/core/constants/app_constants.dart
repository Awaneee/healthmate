import 'package:flutter/foundation.dart' show kIsWeb;

const bool demoMode = false;

// On web the app is served by tool/web_gateway.mjs, which proxies every
// backend under the page's own origin (needed for the auth cookie).
String get _webOrigin => Uri.base.origin;
String get _webWsOrigin => _webOrigin.replaceFirst(RegExp('^http'), 'ws');

// AUD subjective backend (auth, onboarding, weekly check-ins).
// Android emulator: http://10.0.2.2:3000
String get audBaseUrl => kIsWeb ? _webOrigin : 'http://localhost:3000';

// Objective monitoring backend (ESP32 -> Node.js/TypeScript backend).
// Android emulator uses 10.0.2.2 to reach the host machine.
// For physical device, replace with your LAN IP (e.g. http://192.168.1.x:8080).
String get objectiveHttpBase => kIsWeb ? _webOrigin : 'http://172.17.89.28:8080';
String get objectiveWsBase => kIsWeb ? _webWsOrigin : 'ws://172.17.89.28:8080';

// The device_id configured in the backend's OBJECTIVE_DEVICE_ID env var.
const String objectiveDeviceId = 'ESP32-0C2202BF1388';

// LangGraph server URL. Android emulator reaches host machine via 10.0.2.2.
// Change to http://localhost:2024 for iOS simulator/web, or your LAN IP for a physical device.
String get langGraphBaseUrl => kIsWeb ? '$_webOrigin/langgraph' : 'http://localhost:2024';
const String langGraphAssistantId = 'retrieval_graph';

const String appName = 'HealthMate';
const String appTagline = 'Your health. Your recovery. Your support.';

const String demoPatientEmail = 'patient.demo@example.test';
const String demoPatientPassword = 'DemoPatient!2026';
const String demoClinicianEmail = 'clinician.demo@example.test';
const String demoClinicianPassword = 'DemoClinician!2026';
const String demoAdminEmail = 'admin.demo@example.test';
const String demoAdminPassword = 'DemoAdmin!2026';
// Legacy aliases kept for existing code that references them
const String demoDoctorEmail = demoClinicianEmail;
const String demoPassword = demoPatientPassword;

const String emergencyDisclaimer =
    'If you are in immediate danger, please call emergency services or go to your nearest emergency room.';

const String aiDisclaimer =
    'AI-assisted research output. Requires professional interpretation. Not a clinical diagnosis.';

const String generalDisclaimer =
    'This information is for general support only and is not a substitute for professional medical advice.';
