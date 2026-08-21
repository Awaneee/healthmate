# HealthMate

**"Your health. Your recovery. Your support."**

HealthMate is a Flutter mobile app built to support patients recovering from substance addiction, with a paired clinical dashboard for their doctors.

---

## Core purpose

The app bridges the gap between clinical check-ins by giving patients continuous self-monitoring tools and an AI support chatbot, while giving doctors a real-time view of each patient's recovery progress and physiological data.

---

## Two roles

### Patient
- **Recovery dashboard** — tracks sober days (toward a 90-day goal), craving intensity (0–10), and mood level at a glance.
- **Daily check-in** — subjective self-report capturing how the patient is feeling.
- **AI chatbot** — a conversational support agent (backed by a LangGraph server) that can initiate inline check-ins, surface quick-reply prompts, and escalate to an emergency card if the patient expresses crisis signals.
- **Health monitoring** — views EEG and ECG recording history with signal quality and heart rate data.
- **Live sensor stream** — connects to an ESP32 wearable device over WebSocket to display real-time ECG, PPG (red + IR), GSR (galvanic skin response), IMU (motion), and temperature waveforms.
- **Sensor snapshot** — at-a-glance readings for heart rate, SpO2, body temperature, and activity level.

### Doctor
- **Patient list** — all assigned patients with last EEG timestamp, last check-in time, sober days, and a "Requires Review" flag (triggered when sober days < 7 or craving intensity > 6).
- **Patient detail** — deep dive into an individual patient's recovery profile, substance history, and health recordings.
- **Stats summary** — total patients, patients needing review, and today's recording count.

---

## Key technical pieces

| Piece | Detail |
|---|---|
| Framework | Flutter (Dart), multi-platform |
| State management | Provider |
| Navigation | go_router |
| Charts | fl_chart |
| Objective monitoring backend | Node.js/TypeScript server; ESP32 pushes data over WebSocket |
| AI chatbot backend | LangGraph server (`retrieval_graph` assistant) |
| Auth | Mock auth service (demo accounts: `patient@healthmate.demo` / `doctor@healthmate.demo`) |
| Data | Mock repositories (no live backend for patient/doctor data yet) |

---

## Signal types captured from ESP32

- **ECG** — raw ADC cardiac signal
- **PPG Red / PPG IR** — photoplethysmography for SpO2 derivation
- **GSR** — galvanic skin response (stress/arousal proxy)
- **IMU** — accelerometer magnitude (movement/activity)
- **Temperature** — body temperature in °C

---

## What it is NOT (yet)

- Not connected to a real patient/doctor database (mock data only outside objective monitoring).
- The chatbot is rule-based with LangGraph backing; it is not a clinical diagnostic tool.
- EEG/ECG history screens show mock records, not live recordings from the ESP32.
