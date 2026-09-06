import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/objective_provider.dart';
import '../../providers/patient_provider.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/demo_badge.dart';
import '../../shared/widgets/loading_widget.dart';

class PatientDashboardScreen extends StatefulWidget {
  const PatientDashboardScreen({super.key});

  @override
  State<PatientDashboardScreen> createState() => _PatientDashboardScreenState();
}

class _PatientDashboardScreenState extends State<PatientDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      context.read<PatientProvider>().loadPatientData(auth.currentUser!.id);
    });
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PatientProvider>();

    return Scaffold(
      backgroundColor: AppTheme.surface,
      body: SafeArea(
        child: provider.isLoading
            ? const LoadingWidget(message: 'Loading your health data...')
            : RefreshIndicator(
                onRefresh: () async {
                  final auth = context.read<AuthProvider>();
                  await context.read<PatientProvider>().loadPatientData(auth.currentUser!.id);
                },
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(child: _buildHeader(provider)),
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          _buildRecoveryCard(provider),
                          const SizedBox(height: 16),
                          _buildCheckInCard(),
                          const SizedBox(height: 16),
                          _buildHealthSection(provider),
                          const SizedBox(height: 16),
                          _buildAudCard(),
                          const SizedBox(height: 100),
                        ]),
                      ),
                    ),
                  ],
                ),
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go('/patient/home/chatbot'),
        backgroundColor: AppTheme.primary,
        icon: const Icon(Icons.chat_bubble_outline_rounded, color: Colors.white),
        label: const Text('Support', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
      ),
    );
  }

  Widget _buildHeader(PatientProvider provider) {
    final name = provider.patient?.name.split(' ').first ?? 'there';
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1A73E8), Color(0xFF0D47A1)],
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${_greeting()}, $name', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white)),
            const SizedBox(height: 4),
            Text("Let's take care of you today.", style: TextStyle(fontSize: 14, color: Colors.white.withValues(alpha: 0.8))),
          ]),
          const DemoBadge(),
        ]),
        const SizedBox(height: 16),
        Row(children: [
          _headerStat('Sober Days', '${provider.patient?.recoveryProfile.soberDays ?? 0}', Icons.star_rounded, Colors.amber),
          const SizedBox(width: 12),
          _headerStat('Craving', '${provider.patient?.recoveryProfile.cravingIntensity ?? 0}/10', Icons.trending_down_rounded, Colors.greenAccent),
          const SizedBox(width: 12),
          Builder(builder: (ctx) {
            final obj = ctx.watch<ObjectiveProvider>();
            final connected = obj.status?.deviceConnected == true;
            return _headerStat('Sensor', connected ? 'Live' : 'Off', Icons.sensors_rounded, connected ? Colors.greenAccent : Colors.white54);
          }),
        ]),
      ]),
    );
  }

  Widget _headerStat(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
          Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 11)),
        ]),
      ),
    );
  }

  Widget _buildRecoveryCard(PatientProvider provider) {
    final profile = provider.patient?.recoveryProfile;
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: AppTheme.recoveryColor.withValues(alpha: 0.1), shape: BoxShape.circle),
            child: const Icon(Icons.self_improvement_rounded, color: AppTheme.recoveryColor, size: 20),
          ),
          const SizedBox(width: 10),
          const Text('Recovery Journey', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
        ]),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${profile?.soberDays ?? 0}', style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800, color: AppTheme.primary)),
              const Text('days sober', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
            ]),
          ),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Current goal', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
              const SizedBox(height: 4),
              Text(profile?.currentGoal ?? '—', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
              const SizedBox(height: 10),
              const Text('Craving today', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
              const SizedBox(height: 4),
              Row(children: [
                Text('${profile?.cravingIntensity ?? 0} / 10',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: _cravingColor(profile?.cravingIntensity ?? 0),
                    )),
              ]),
            ]),
          ),
        ]),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: (profile?.soberDays ?? 0) / 90,
            backgroundColor: AppTheme.divider,
            color: AppTheme.recoveryColor,
            minHeight: 8,
          ),
        ),
        const SizedBox(height: 6),
        Text('${((profile?.soberDays ?? 0) / 90 * 100).round()}% toward 90-day goal',
            style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
      ]),
    );
  }

  Color _cravingColor(int level) {
    if (level <= 3) return AppTheme.success;
    if (level <= 6) return AppTheme.warning;
    return AppTheme.error;
  }

  Widget _buildCheckInCard() {
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Daily Check-in', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
          const SizedBox(height: 6),
          const Text('How are you feeling today?', style: TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
        ])),
        ElevatedButton(
          onPressed: () => context.go('/patient/recovery/checkin'),
          style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
          child: const Text('Start Check-in', style: TextStyle(fontSize: 13)),
        ),
      ]),
    );
  }

  Widget _buildHealthSection(PatientProvider provider) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Health Monitoring', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: _healthCard(
          'EEG',
          Icons.psychology_rounded,
          AppTheme.eegColor,
          [
            'Latest: Today, 10:42 AM',
            'Signal: ${provider.latestEEG?.signalQuality ?? "Good"}',
            'Analysis: Available',
          ],
          onTap: () => context.go('/patient/health'),
        )),
        const SizedBox(width: 12),
        Expanded(child: _healthCard(
          'ECG',
          Icons.monitor_heart_rounded,
          AppTheme.ecgColor,
          [
            'Heart rate: ${provider.latestECG?.heartRate ?? 74} BPM',
            'Latest: Today, 10:44 AM',
            'Rhythm: Normal',
          ],
          onTap: () => context.go('/patient/health'),
        )),
      ]),
      const SizedBox(height: 12),
      _sensorsCard(provider),
    ]);
  }

  Widget _healthCard(String title, IconData icon, Color color, List<String> lines, {VoidCallback? onTap}) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 8),
          Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
        ]),
        const SizedBox(height: 10),
        ...lines.map((l) => Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: Text(l, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
        )),
      ]),
    );
  }

  Widget _sensorsCard(PatientProvider provider) {
    final obj = context.watch<ObjectiveProvider>();
    final connected = obj.status?.deviceConnected == true;
    final hasTemp = obj.tempPoints.isNotEmpty;
    final tempC = hasTemp ? obj.tempPoints.last.value.toStringAsFixed(1) : '—';
    final hasPpg = obj.ppgRedPoints.isNotEmpty;
    final hasImu = obj.imuPoints.isNotEmpty;

    return AppCard(
      onTap: () => context.go('/patient/health/sensors'),
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: AppTheme.sensorColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
            child: const Icon(Icons.sensors_rounded, color: AppTheme.sensorColor, size: 18),
          ),
          const SizedBox(width: 8),
          const Text('Sensors', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: (connected ? AppTheme.success : AppTheme.textSecondary).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(children: [
              Container(
                width: 6, height: 6,
                decoration: BoxDecoration(
                  color: connected ? AppTheme.success : AppTheme.textSecondary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                connected ? 'Connected' : 'Not connected',
                style: TextStyle(
                  fontSize: 11,
                  color: connected ? AppTheme.success : AppTheme.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ]),
          ),
        ]),
        const SizedBox(height: 14),
        connected
            ? Row(children: [
                _sensorStat(Icons.favorite_rounded, hasPpg ? 'Live' : '—', 'Heart Rate', Colors.red),
                _sensorStat(Icons.water_drop_rounded, hasPpg ? 'Live' : '—', 'SpO2', Colors.blue),
                _sensorStat(Icons.thermostat_rounded, hasTemp ? '$tempC°C' : '—', 'Temp', Colors.orange),
                _sensorStat(Icons.directions_walk_rounded, hasImu ? 'Live' : '—', 'Activity', AppTheme.success),
              ])
            : const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Connect your ESP32 device to view live sensor data.',
                  style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                ),
              ),
      ]),
    );
  }

  Widget _buildAudCard() {
    return AppCard(
      onTap: () => context.go('/aud/patient/home'),
      padding: const EdgeInsets.all(20),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFF7B1FA2).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.local_hospital_rounded, color: Color(0xFF7B1FA2), size: 22),
        ),
        const SizedBox(width: 14),
        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('AUD Monitoring', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
          SizedBox(height: 4),
          Text('Weekly check-ins & recovery tracking', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
        ])),
        const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: AppTheme.textSecondary),
      ]),
    );
  }

  Widget _sensorStat(IconData icon, String value, String label, Color color) {
    return Expanded(
      child: Column(children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
        Text(label, style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary)),
      ]),
    );
  }
}
