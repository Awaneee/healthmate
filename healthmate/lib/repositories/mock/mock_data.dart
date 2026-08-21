import 'dart:math';
import '../../models/patient.dart';
import '../../models/recovery_profile.dart';
import '../../models/doctor.dart';
import '../../models/eeg_record.dart';
import '../../models/ecg_record.dart';
import '../../models/sensor_reading.dart';
import '../../models/check_in.dart';
import '../../models/health_alert.dart';

class MockData {
  static final _rng = Random(42);

  // --- EEG waveform generation ---
  static List<double> _eegChannel(int samples, double freq, double amp) {
    return List.generate(samples, (i) {
      final t = i / 256.0;
      return amp * sin(2 * pi * freq * t) +
          (amp * 0.3) * sin(2 * pi * freq * 2.1 * t) +
          (amp * 0.1) * (_rng.nextDouble() - 0.5);
    });
  }

  // --- ECG waveform generation ---
  static List<double> _ecgWaveform(int samples) {
    final wave = <double>[];
    for (int i = 0; i < samples; i++) {
      final phase = (i % 128) / 128.0;
      double v = 0;
      if (phase < 0.1) v = phase * 2;
      else if (phase < 0.15) v = 0.2 - (phase - 0.1) * 4;
      else if (phase < 0.2) v = phase * 0.5;
      else if (phase < 0.25) v = 1.0 - (phase - 0.2) * 20;
      else if (phase < 0.3) v = (phase - 0.25) * 4 - 1.0;
      else if (phase < 0.4) v = -0.2 + (phase - 0.3) * 2;
      else if (phase < 0.5) v = 0.2 * sin(2 * pi * (phase - 0.4) * 5);
      else v = 0.02 * (_rng.nextDouble() - 0.5);
      wave.add(v + 0.01 * (_rng.nextDouble() - 0.5));
    }
    return wave;
  }

  // --- Connectivity matrix ---
  static ConnectivityMatrix _connectivity(List<String> channels) {
    final n = channels.length;
    final matrix = List.generate(n, (i) =>
      List.generate(n, (j) {
        if (i == j) return 1.0;
        final base = 0.2 + _rng.nextDouble() * 0.6;
        return double.parse(base.toStringAsFixed(2));
      })
    );
    return ConnectivityMatrix(
      matrix: matrix,
      channelNames: channels,
      averageConnectivity: 0.54,
      strongestConnections: ['Fp1-F3', 'C3-P3', 'F4-C4', 'P4-O2'],
    );
  }

  // --- Patients ---
  static final Patient demoPatient = Patient(
    id: 'p001',
    name: 'Aarav Sharma',
    age: 24,
    dateOfBirth: DateTime(2001, 4, 12),
    gender: 'Male',
    height: 175,
    weight: 70,
    email: 'patient@healthmate.demo',
    doctorId: 'd001',
    recoveryProfile: RecoveryProfile(
      id: 'rp001',
      patientId: 'p001',
      soberDays: 12,
      currentGoal: 'Stay substance-free',
      hasAttemptedQuitBefore: true,
      numberOfPreviousRelapses: 2,
      currentlyInTreatment: true,
      currentMedications: ['Naltrexone 50mg'],
      commonTriggers: ['Social situations', 'Stress at work', 'Loneliness'],
      cravingFrequency: 4,
      cravingIntensity: 3,
      stressLevel: 5,
      sleepQuality: 6,
      moodLevel: 7,
      socialSupport: 'Moderate',
      copingStrategies: ['Exercise', 'Deep breathing', 'Calling a friend'],
    ),
    substanceHistory: SubstanceHistory(
      hasUsed: true,
      substanceType: 'Alcohol',
      otherSubstances: ['Cannabis'],
      ageOfFirstUse: 18,
      durationOfUse: '6 years',
      frequency: 'Daily',
      routeOfAdministration: 'Oral',
      lastUseDate: DateTime.now().subtract(const Duration(days: 12)),
    ),
  );

  static final List<Patient> allPatients = [
    demoPatient,
    Patient(
      id: 'p002',
      name: 'Priya Mehta',
      age: 31,
      dateOfBirth: DateTime(1994, 8, 22),
      gender: 'Female',
      height: 162,
      weight: 58,
      email: 'priya@healthmate.demo',
      doctorId: 'd001',
      recoveryProfile: RecoveryProfile(
        id: 'rp002',
        patientId: 'p002',
        soberDays: 45,
        currentGoal: 'Maintain sobriety',
        hasAttemptedQuitBefore: true,
        numberOfPreviousRelapses: 1,
        currentlyInTreatment: true,
        currentMedications: [],
        commonTriggers: ['Family conflict', 'Anxiety'],
        cravingFrequency: 2,
        cravingIntensity: 4,
        stressLevel: 6,
        sleepQuality: 5,
        moodLevel: 6,
        socialSupport: 'Strong',
        copingStrategies: ['Yoga', 'Journaling'],
      ),
      substanceHistory: SubstanceHistory(
        hasUsed: true,
        substanceType: 'Opioids',
        ageOfFirstUse: 22,
        durationOfUse: '3 years',
        frequency: 'Weekly',
        lastUseDate: DateTime.now().subtract(const Duration(days: 45)),
      ),
    ),
    Patient(
      id: 'p003',
      name: 'Rohan Kapoor',
      age: 28,
      dateOfBirth: DateTime(1997, 1, 5),
      gender: 'Male',
      height: 180,
      weight: 78,
      email: 'rohan@healthmate.demo',
      doctorId: 'd001',
      recoveryProfile: RecoveryProfile(
        id: 'rp003',
        patientId: 'p003',
        soberDays: 3,
        currentGoal: 'Reduce use gradually',
        hasAttemptedQuitBefore: false,
        numberOfPreviousRelapses: 0,
        currentlyInTreatment: true,
        currentMedications: ['Bupropion 150mg'],
        commonTriggers: ['Peer pressure', 'Boredom'],
        cravingFrequency: 7,
        cravingIntensity: 7,
        stressLevel: 8,
        sleepQuality: 4,
        moodLevel: 4,
        socialSupport: 'Low',
        copingStrategies: ['Walking', 'Music'],
      ),
      substanceHistory: SubstanceHistory(
        hasUsed: true,
        substanceType: 'Nicotine',
        ageOfFirstUse: 16,
        durationOfUse: '12 years',
        frequency: 'Daily',
        lastUseDate: DateTime.now().subtract(const Duration(days: 3)),
      ),
    ),
    Patient(
      id: 'p004',
      name: 'Ananya Singh',
      age: 35,
      dateOfBirth: DateTime(1990, 11, 30),
      gender: 'Female',
      height: 158,
      weight: 62,
      email: 'ananya@healthmate.demo',
      doctorId: 'd001',
      recoveryProfile: RecoveryProfile(
        id: 'rp004',
        patientId: 'p004',
        soberDays: 120,
        currentGoal: 'Long-term recovery',
        hasAttemptedQuitBefore: true,
        numberOfPreviousRelapses: 3,
        currentlyInTreatment: false,
        currentMedications: [],
        commonTriggers: ['Relationship stress'],
        cravingFrequency: 1,
        cravingIntensity: 2,
        stressLevel: 3,
        sleepQuality: 8,
        moodLevel: 8,
        socialSupport: 'Strong',
        copingStrategies: ['Meditation', 'Support group'],
      ),
      substanceHistory: SubstanceHistory(
        hasUsed: true,
        substanceType: 'Alcohol',
        ageOfFirstUse: 20,
        durationOfUse: '10 years',
        lastUseDate: DateTime.now().subtract(const Duration(days: 120)),
      ),
    ),
  ];

  // --- Doctor ---
  static final Doctor demoDoctor = Doctor(
    id: 'd001',
    name: 'Dr. Kavita Nair',
    specialty: 'Addiction Medicine & Neuropsychiatry',
    organization: 'HealthMate Recovery Center',
    email: 'doctor@healthmate.demo',
    patientIds: ['p001', 'p002', 'p003', 'p004'],
    totalPatients: 24,
    requiresReview: 4,
    todayRecordings: 12,
  );

  // --- EEG Records ---
  static final List<EEGRecord> eegRecords = [
    EEGRecord(
      id: 'eeg001',
      patientId: 'p001',
      recordedAt: DateTime.now().subtract(const Duration(hours: 2)),
      durationSeconds: 300,
      channelCount: 8,
      signalQuality: 'Good',
      channels: [
        EEGChannel(name: 'Fp1', samples: _eegChannel(512, 10, 1.2)),
        EEGChannel(name: 'Fp2', samples: _eegChannel(512, 9.5, 1.1)),
        EEGChannel(name: 'F3', samples: _eegChannel(512, 8, 0.9)),
        EEGChannel(name: 'F4', samples: _eegChannel(512, 11, 1.0)),
        EEGChannel(name: 'C3', samples: _eegChannel(512, 12, 0.8)),
        EEGChannel(name: 'C4', samples: _eegChannel(512, 13, 0.85)),
        EEGChannel(name: 'P3', samples: _eegChannel(512, 7, 1.3)),
        EEGChannel(name: 'P4', samples: _eegChannel(512, 6, 1.25)),
      ],
      frequencyBands: const EEGFrequencyBands(
        delta: 28.4, theta: 22.1, alpha: 31.7, beta: 14.2, gamma: 3.6,
      ),
      aiAnalysis: const EEGAIAnalysis(
        cnnLstmClassification: 'Elevated Theta Activity',
        cnnLstmConfidence: 0.87,
        transformerClassification: 'Frontal Asymmetry Pattern',
        transformerConfidence: 0.84,
        interpretation: 'Patterns consistent with early recovery phase. Elevated theta may indicate craving-related neural activity.',
      ),
      connectivity: _connectivity(['Fp1', 'Fp2', 'F3', 'F4', 'C3', 'C4', 'P3', 'P4']),
    ),
    EEGRecord(
      id: 'eeg002',
      patientId: 'p001',
      recordedAt: DateTime.now().subtract(const Duration(days: 1)),
      durationSeconds: 300,
      channelCount: 8,
      signalQuality: 'Excellent',
      channels: [
        EEGChannel(name: 'Fp1', samples: _eegChannel(512, 10.2, 1.1)),
        EEGChannel(name: 'Fp2', samples: _eegChannel(512, 9.8, 1.0)),
        EEGChannel(name: 'F3', samples: _eegChannel(512, 8.2, 0.95)),
        EEGChannel(name: 'F4', samples: _eegChannel(512, 11.2, 1.05)),
        EEGChannel(name: 'C3', samples: _eegChannel(512, 12.1, 0.82)),
        EEGChannel(name: 'C4', samples: _eegChannel(512, 13.2, 0.88)),
        EEGChannel(name: 'P3', samples: _eegChannel(512, 7.1, 1.28)),
        EEGChannel(name: 'P4', samples: _eegChannel(512, 6.2, 1.22)),
      ],
      frequencyBands: const EEGFrequencyBands(
        delta: 25.1, theta: 19.8, alpha: 35.2, beta: 16.4, gamma: 3.5,
      ),
      aiAnalysis: const EEGAIAnalysis(
        cnnLstmClassification: 'Normal Recovery Pattern',
        cnnLstmConfidence: 0.79,
        transformerClassification: 'Stable Neural Activity',
        transformerConfidence: 0.82,
        interpretation: 'Improved alpha activity compared to previous session. Signs of neural stabilization.',
      ),
      connectivity: _connectivity(['Fp1', 'Fp2', 'F3', 'F4', 'C3', 'C4', 'P3', 'P4']),
    ),
  ];

  // --- ECG Records ---
  static final List<ECGRecord> ecgRecords = [
    ECGRecord(
      id: 'ecg001',
      patientId: 'p001',
      recordedAt: DateTime.now().subtract(const Duration(hours: 2)),
      durationSeconds: 30,
      heartRate: 74,
      signalQuality: 'Good',
      waveformSamples: _ecgWaveform(512),
      rhythm: 'Normal Sinus Rhythm',
      interpretation: 'Heart rate within normal range. No significant arrhythmia detected.',
    ),
    ECGRecord(
      id: 'ecg002',
      patientId: 'p001',
      recordedAt: DateTime.now().subtract(const Duration(days: 1)),
      durationSeconds: 30,
      heartRate: 78,
      signalQuality: 'Excellent',
      waveformSamples: _ecgWaveform(512),
      rhythm: 'Normal Sinus Rhythm',
      interpretation: 'Slightly elevated resting heart rate. Within acceptable range for recovery phase.',
    ),
    ECGRecord(
      id: 'ecg003',
      patientId: 'p001',
      recordedAt: DateTime.now().subtract(const Duration(days: 3)),
      durationSeconds: 30,
      heartRate: 82,
      signalQuality: 'Good',
      waveformSamples: _ecgWaveform(512),
      rhythm: 'Normal Sinus Rhythm',
      interpretation: 'Heart rate trending downward, which is a positive indicator.',
    ),
  ];

  // --- Sensor Readings ---
  static final SensorReading latestSensorReading = SensorReading(
    id: 's001',
    patientId: 'p001',
    recordedAt: DateTime.now(),
    heartRate: 74,
    spO2: 98,
    temperature: 36.7,
    activityLevel: 'Moderate',
    eda: 2.3,
    heartRateTrend: [72, 74, 76, 73, 74, 75, 74, 73, 74, 74],
    spO2Trend: [97, 98, 98, 99, 98, 98, 97, 98, 98, 98],
    temperatureTrend: [36.5, 36.6, 36.7, 36.7, 36.8, 36.7, 36.6, 36.7, 36.7, 36.7],
  );

  // --- Check-ins ---
  static final List<CheckIn> checkIns = [
    CheckIn(
      id: 'ci001',
      patientId: 'p001',
      createdAt: DateTime.now().subtract(const Duration(hours: 3)),
      cravingLevel: 3,
      stressLevel: 5,
      moodLevel: 7,
      sleepQuality: 6,
      triggerExposure: false,
      substanceUse: false,
      notes: 'Feeling better today. Had a good walk in the morning.',
      triggers: [],
    ),
    CheckIn(
      id: 'ci002',
      patientId: 'p001',
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
      cravingLevel: 5,
      stressLevel: 7,
      moodLevel: 5,
      sleepQuality: 4,
      triggerExposure: true,
      substanceUse: false,
      notes: 'Ran into an old friend who offered a drink. Declined but it was hard.',
      triggers: ['Social situation', 'Peer pressure'],
    ),
    CheckIn(
      id: 'ci003',
      patientId: 'p001',
      createdAt: DateTime.now().subtract(const Duration(days: 2)),
      cravingLevel: 2,
      stressLevel: 4,
      moodLevel: 8,
      sleepQuality: 7,
      triggerExposure: false,
      substanceUse: false,
    ),
    CheckIn(
      id: 'ci004',
      patientId: 'p001',
      createdAt: DateTime.now().subtract(const Duration(days: 4)),
      cravingLevel: 6,
      stressLevel: 8,
      moodLevel: 4,
      sleepQuality: 3,
      triggerExposure: true,
      substanceUse: false,
      triggers: ['Work stress'],
    ),
    CheckIn(
      id: 'ci005',
      patientId: 'p001',
      createdAt: DateTime.now().subtract(const Duration(days: 6)),
      cravingLevel: 4,
      stressLevel: 5,
      moodLevel: 6,
      sleepQuality: 6,
      triggerExposure: false,
      substanceUse: false,
    ),
    CheckIn(
      id: 'ci006',
      patientId: 'p001',
      createdAt: DateTime.now().subtract(const Duration(days: 8)),
      cravingLevel: 7,
      stressLevel: 6,
      moodLevel: 5,
      sleepQuality: 5,
      triggerExposure: false,
      substanceUse: false,
    ),
  ];

  // --- Health Alerts ---
  static final List<HealthAlert> healthAlerts = [
    HealthAlert(
      id: 'ha001',
      patientId: 'p001',
      title: 'Elevated Craving Score',
      message: 'Your craving score was 7/10 yesterday. Remember to use your coping strategies.',
      severity: AlertSeverity.medium,
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
    ),
    HealthAlert(
      id: 'ha002',
      patientId: 'p001',
      title: 'Poor Sleep Quality',
      message: 'Sleep quality has been below average for 3 days. Poor sleep can increase cravings.',
      severity: AlertSeverity.low,
      createdAt: DateTime.now().subtract(const Duration(days: 2)),
    ),
    HealthAlert(
      id: 'ha003',
      patientId: 'p001',
      title: '12 Day Milestone',
      message: 'Congratulations! You have reached 12 days of sobriety. Keep going!',
      severity: AlertSeverity.low,
      createdAt: DateTime.now(),
      isRead: true,
    ),
  ];

  // --- Doctor Notes ---
  static final List<DoctorNote> doctorNotes = [
    DoctorNote(
      id: 'dn001',
      patientId: 'p001',
      doctorId: 'd001',
      content: 'Patient showing good progress. EEG theta patterns improving. Continue current medication plan. Follow-up in 2 weeks.',
      createdAt: DateTime.now().subtract(const Duration(days: 2)),
    ),
    DoctorNote(
      id: 'dn002',
      patientId: 'p001',
      doctorId: 'd001',
      content: 'Initial assessment complete. Patient motivated and engaged. Risk of relapse: moderate. Recommend daily check-ins.',
      createdAt: DateTime.now().subtract(const Duration(days: 12)),
    ),
  ];

  // --- Brain Network Metrics ---
  static final BrainNetworkMetrics brainNetworkMetrics = BrainNetworkMetrics(
    networkDensity: 0.42,
    averageDegree: 6.8,
    clusteringCoefficient: 0.31,
    importantChannels: [
      ChannelImportance(channelName: 'Fp1', score: 0.89, role: 'Prefrontal — decision making'),
      ChannelImportance(channelName: 'F3', score: 0.82, role: 'Frontal — executive function'),
      ChannelImportance(channelName: 'C3', score: 0.76, role: 'Central — motor control'),
      ChannelImportance(channelName: 'P3', score: 0.71, role: 'Parietal — attention'),
      ChannelImportance(channelName: 'Fp2', score: 0.68, role: 'Prefrontal — impulse control'),
    ],
  );
}
