<div align="center">

<img src="docs/screenshots/splash.png" width="180" alt="HealthMate splash screen" />

# HealthMate

**Your health. Your recovery. Your support.**

A mobile companion for people recovering from **Alcohol Use Disorder (AUD)**. It brings together
weekly check-ins, a wearable sensor that streams heart, pulse, skin and movement signals, an AI
support assistant and crisis help, in one app.

![Flutter](https://img.shields.io/badge/Flutter-3-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3-0175C2?logo=dart&logoColor=white)
![ESP32](https://img.shields.io/badge/Wearable-ESP32-E7352C?logo=espressif&logoColor=white)
![Node.js](https://img.shields.io/badge/Backends-Node.js-339933?logo=node.js&logoColor=white)
![LangGraph](https://img.shields.io/badge/AI-LangGraph-1C3C3C)

<img src="docs/screenshots/home.png" width="200" alt="Home" />
<img src="docs/screenshots/today.png" width="200" alt="Monitor – Today" />
<img src="docs/screenshots/live_chest.png" width="200" alt="Monitor – Live" />
<img src="docs/screenshots/chat_reply.png" width="200" alt="AI support chat" />

</div>

---

## Contents

- [Why HealthMate](#why-healthmate)
- [Features](#features)
  - [Sign-up and AUDIT-C onboarding](#1-sign-up-and-audit-c-onboarding)
  - [Home and weekly check-in](#2-home-and-weekly-check-in)
  - [Wearable monitoring](#3-wearable-monitoring)
  - [AI support chat](#4-ai-support-chat)
  - [Help and Profile](#5-help-and-profile)
- [Branches](#branches)
- [How it works](#how-it-works)
- [The wearable](#the-wearable)
- [Getting started](#getting-started)
- [Tech stack](#tech-stack)
- [Disclaimer](#disclaimer)

---

## Why HealthMate

Recovery happens mostly **between** clinic visits. HealthMate keeps patients supported during that
time:

- 📝 **Self-reported progress**: an AUDIT-C screening at the start and a short weekly check-in.
- 💓 **Objective monitoring**: a wearable sensor that records heart rate, pulse, skin response,
  movement and skin temperature, explained in plain language.
- 💬 **Support in the moment**: an AI assistant for cravings and stress, with safety checks on
  every reply.
- 🆘 **Help that is always there**: crisis lines and a personal safety plan, available even offline.

---

## Features

### 1. Sign-up and AUDIT-C onboarding

New patients create an account and answer the three standard **AUDIT-C** questions about their
drinking. The 0–12 score updates live as they answer, answers are saved as they go, and finishing
onboarding sets up the patient's weekly check-in schedule.

<p align="center">
  <img src="docs/screenshots/splash.png" width="230" alt="Splash screen" />
  &nbsp;
  <img src="docs/screenshots/onboarding.png" width="230" alt="AUDIT-C onboarding" />
</p>

### 2. Home and weekly check-in

**Home** is the patient's dashboard: the current week's check-in with its due date, quick links,
engagement status (for example *check-in overdue*) and the AUDIT-C baseline score.

The **weekly check-in** is a short guided questionnaire covering alcohol use, challenges and
recovery support, followed by a review step. Every step autosaves. Past check-ins can be opened
and corrected from **Check-in history**.

<p align="center">
  <img src="docs/screenshots/home.png" width="230" alt="Home" />
  &nbsp;
  <img src="docs/screenshots/checkin.png" width="230" alt="Weekly check-in" />
  &nbsp;
  <img src="docs/screenshots/history.png" width="230" alt="Check-in history" />
</p>

### 3. Wearable monitoring

HealthMate works with a two-node wearable. The **chest sensor** records the heart (ECG) and chest
movement; the **wrist sensor** records pulse (PPG), skin response (GSR), wrist movement and skin
temperature. Every measurement is explained in plain words, and every chart has labelled time
and value axes.

| View | What the patient sees |
|---|---|
| **Today** | Latest heart rate (10-second average, updated every 10 s) and the last full minute, a 5-minute heart-rate chart, and 30-minute charts for pulse, skin response, movement and wrist skin temperature. Also shows whether both sensors recorded, and seated heart-rate check sessions. |
| **Trends** | 1-hour, 24-hour and whole-course history. Missing readings stay as gaps, never filled in, and recording coverage is shown for the period. |
| **Live** | Press **Start** and the signals scroll in live, grouped by chest and wrist sensor, with *seconds ago → now* on the time axis. |

<p align="center">
  <img src="docs/screenshots/today.png" width="230" alt="Today" />
  &nbsp;
  <img src="docs/screenshots/today_charts.png" width="230" alt="Today – measurement charts" />
  &nbsp;
  <img src="docs/screenshots/trends.png" width="230" alt="Trends" />
</p>
<p align="center">
  <img src="docs/screenshots/live_chest.png" width="230" alt="Live – chest sensor" />
  &nbsp;
  <img src="docs/screenshots/live_wrist.png" width="230" alt="Live – wrist sensor" />
</p>

**With the real ESP32 connected** (branch [`esp32-live`](https://github.com/Awaneee/healthmate/tree/esp32-live)), the **Device**
tab shows whether the wearable is connected and lets the patient start and stop a recording.
While recording it shows:

- live ECG, PPG (red and infrared), GSR, movement and temperature charts;
- a new analysis every 10 seconds, with a quality grade per sensor, the measured features and an
  overall finding (for example *no material change from session baseline*);
- a **History** of recorded sessions with a full **replay** player and a whole-session summary.

Gaps, disconnections and device restarts are shown as breaks in the line rather than hidden.

### 4. AI support chat

A supportive assistant for cravings, stress and questions. Patients can tap a suggestion
(*"I'm having a craving"*, *"Help me calm down"*, …) or type freely.

- **Quick check-in**: for a craving, it can ask three optional questions: *Is alcohol nearby?
  How confident do you feel? What kind of support would help?* It then tailors its reply, for
  example with a grounding exercise.
- **Safety first**: every message is risk-checked on the server. Signs of danger, a medical
  emergency, withdrawal or medication questions get vetted safety responses pointing to
  emergency help, never free-form AI advice.
- **Works offline**: if the server can't be reached, the app falls back to built-in supportive
  responses.

<p align="center">
  <img src="docs/screenshots/chat_welcome.png" width="200" alt="Chat opens" />
  <img src="docs/screenshots/chat_checkin.png" width="200" alt="Quick check-in offered" />
  <img src="docs/screenshots/chat_answered.png" width="200" alt="Check-in answered" />
  <img src="docs/screenshots/chat_reply.png" width="200" alt="Tailored reply" />
</p>

### 5. Help and Profile

**Help** puts crisis contacts first: Emergency 112 / 911, Tele-MANAS (India) 14416 and SAMHSA
(US) 1-800-662-4357. Below them are the patient's safety plan, resources, schedule, progress and
quick coping tools such as box breathing.

**Profile** holds the account, AUDIT-C baseline, records (check-in history, monitoring summary,
progress), preferences and a live status of every connected service.

<p align="center">
  <img src="docs/screenshots/help.png" width="230" alt="Help" />
  &nbsp;
  <img src="docs/screenshots/profile.png" width="230" alt="Profile" />
</p>

---

## Branches

| Branch | Purpose |
|---|---|
| [`esp32-live`](https://github.com/Awaneee/healthmate/tree/esp32-live) | **The real product.** The Device tab reads live data from the ESP32 wearable through the monitoring backend. No mock data. |
| [`demo-mock-data`](https://github.com/Awaneee/healthmate/tree/demo-mock-data) | **Demonstration build** used for the screen recording. The Monitor tab (Today, Trends, Live) runs on a prepared *fictional* case, and Live simulates healthy resting signals as soon as Start is pressed. Add `?stream=device` (web) or `--dart-define=PATIENT_STREAM_SOURCE=device` to switch back to the real ESP32 screen. |

> The screenshots in this README were taken from the demo build. The monitoring data shown is
> from a fictional case, not a real patient.

---

## How it works

```text
            ┌──────────────────────────┐
            │   HealthMate (Flutter)   │
            └─────┬───────┬───────┬────┘
                  │       │       │
   accounts &     │       │       │  chat
   check-ins      │       │       │
        ┌─────────▼──┐ ┌──▼─────────────┐ ┌▼──────────────────┐
        │ AUD backend│ │ Monitoring     │ │ AI support chatbot│
        │ (Node.js + │ │ backend        │ │ (LangGraph +      │
        │ PostgreSQL)│ │ (Node.js +     │ │  OpenRouter LLM)  │
        └────────────┘ │  PostgreSQL)   │ └───────────────────┘
                       └──────▲─────────┘
                              │ Wi-Fi, ~10 packets/s
                       ┌──────┴─────────┐
                       │ ESP32 wearable │
                       └────────────────┘
```

- **AUD backend**: secure sign-in, AUDIT-C onboarding, weekly check-ins, safety evaluation,
  support resources and progress.
- **Monitoring backend**: receives the wearable's data, stores every packet, streams it live to
  the app, runs a 10-second analysis and serves recorded sessions for replay.
- **AI chatbot**: safety triage, quick check-ins and supportive replies grounded in a knowledge
  base.

---

## The wearable

| Node | Measures | Sensors (target design) |
|---|---|---|
| **Chest** | Heart (ECG) · movement | MAX30005 · ICM-42688-P |
| **Wrist** | Pulse (PPG) · skin response (GSR) · movement · skin temperature | MAX86173 with SFH7016 + VEMD8080 · tinyGSR v3 · ICM-42688-P · TMP117 |

The current working prototype is a single ESP32 board (AD8232 ECG, MAX30101 PPG, tinyGSR, MPU6050,
TMP117) running the firmware in [`backend-real/firmware`](backend-real/firmware). It timestamps
every sample on one clock, sends ~100 ms packets over Wi-Fi, and has a built-in setup portal
(`HealthMate-Setup-XXXX`) so it can join a new Wi-Fi network without reflashing. ESP32 boards
need a **2.4 GHz** network.

---

## Getting started

**Prerequisites:** Flutter 3 (Dart 3), Node.js 24, Docker (for PostgreSQL).

```bash
cd healthmate
flutter pub get

# Mobile / emulator
flutter run

# Web
flutter build web --release
node tool/web_gateway.mjs        # serves the app and the backends on one origin
```

- Set the backend addresses and the wearable's device ID in
  `healthmate/lib/core/constants/app_constants.dart`.
- Put the Wi-Fi details and backend host for the ESP32 in its `secrets.h` (next to the `.ino`
  file; this file is git-ignored).
- On `demo-mock-data`, the app opens in demo mode straight away. No wearable or monitoring
  backend is needed to explore the Monitor tab.

---

## Tech stack

| Layer | Technology |
|---|---|
| App | Flutter, Dart, Provider, go_router, fl_chart |
| Accounts & check-ins | Node.js, TypeScript, Better Auth, Prisma, PostgreSQL |
| Wearable monitoring | Node.js, TypeScript, WebSocket, PostgreSQL |
| AI assistant | LangGraph.js, OpenRouter (GPT-4o-mini), Supabase vector store |
| Wearable | ESP32 (Arduino), ECG, PPG, GSR, IMU and temperature sensors |

---

## Disclaimer

HealthMate is a capstone research prototype. It is **not a medical device**: it does not
diagnose, predict withdrawal or give treatment advice, and it never decides that an emergency
exists from a sensor reading. **In an emergency, call your local emergency number.**
