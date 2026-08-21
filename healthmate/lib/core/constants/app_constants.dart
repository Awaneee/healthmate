const bool demoMode = false;

// Objective monitoring backend (ESP32 -> Node.js/TypeScript backend).
// Android emulator uses 10.0.2.2 to reach the host machine.
// For physical device, replace with your LAN IP (e.g. http://192.168.1.x:8080).
const String objectiveHttpBase = 'http://172.17.89.28:8080';
const String objectiveWsBase = 'ws://172.17.89.28:8080';

// The device_id configured in the backend's OBJECTIVE_DEVICE_ID env var.
const String objectiveDeviceId = 'ESP32-0C2202BF1388';

// LangGraph server URL. Android emulator reaches host machine via 10.0.2.2.
// Change to http://localhost:2024 for iOS simulator/web, or your LAN IP for a physical device.
const String langGraphBaseUrl = 'http://localhost:2024';
const String langGraphAssistantId = 'retrieval_graph';

const String appName = 'HealthMate';
const String appTagline = 'Your health. Your recovery. Your support.';

const String demoPatientEmail = 'patient@healthmate.demo';
const String demoDoctorEmail = 'doctor@healthmate.demo';
const String demoPassword = 'password';

const String emergencyDisclaimer =
    'If you are in immediate danger, please call emergency services or go to your nearest emergency room.';

const String aiDisclaimer =
    'AI-assisted research output. Requires professional interpretation. Not a clinical diagnosis.';

const String generalDisclaimer =
    'This information is for general support only and is not a substitute for professional medical advice.';
