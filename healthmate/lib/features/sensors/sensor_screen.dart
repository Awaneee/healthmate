import 'dart:async';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../repositories/mock/mock_sensor_repository.dart';
import '../../models/sensor_reading.dart';
import '../../shared/widgets/app_card.dart';

class SensorScreen extends StatefulWidget {
  const SensorScreen({super.key});

  @override
  State<SensorScreen> createState() => _SensorScreenState();
}

class _SensorScreenState extends State<SensorScreen> {
  SensorReading? _reading;
  StreamSubscription? _sub;

  @override
  void initState() {
    super.initState();
    final repo = context.read<MockSensorRepository>();
    repo.getLatestReading('p001').then((r) { if (mounted) setState(() => _reading = r); });
    _sub = repo.streamLiveReadings('p001').listen((r) { if (mounted) setState(() => _reading = r); });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = _reading;
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        title: const Text('Live Sensors'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Row(children: [
              Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppTheme.success, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              const Text('Hardware connected', style: TextStyle(fontSize: 12, color: AppTheme.success, fontWeight: FontWeight.w600)),
            ]),
          ),
        ],
      ),
      body: r == null
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
                  ),
                  child: const Row(children: [
                    Icon(Icons.info_outline, size: 14, color: Colors.orange),
                    SizedBox(width: 6),
                    Text('Mock hardware data — development mode', style: TextStyle(fontSize: 12, color: Colors.orange)),
                  ]),
                ),
                _SensorCard(
                  icon: Icons.favorite_rounded,
                  color: Colors.red,
                  title: 'Heart Rate',
                  value: '${r.heartRate.round()}',
                  unit: 'BPM',
                  trend: r.heartRateTrend,
                  status: 'Normal range',
                ),
                const SizedBox(height: 12),
                _SensorCard(
                  icon: Icons.water_drop_rounded,
                  color: Colors.blue,
                  title: 'SpO2',
                  value: '${r.spO2.round()}',
                  unit: '%',
                  trend: r.spO2Trend,
                  status: 'Optimal',
                ),
                const SizedBox(height: 12),
                _SensorCard(
                  icon: Icons.thermostat_rounded,
                  color: Colors.orange,
                  title: 'Temperature',
                  value: r.temperature.toStringAsFixed(1),
                  unit: '°C',
                  trend: r.temperatureTrend,
                  status: 'Normal',
                ),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: _SmallCard(
                    icon: Icons.directions_walk_rounded,
                    color: AppTheme.success,
                    title: 'Activity',
                    value: r.activityLevel,
                  )),
                  const SizedBox(width: 12),
                  Expanded(child: _SmallCard(
                    icon: Icons.bolt_rounded,
                    color: const Color(0xFF7C4DFF),
                    title: 'EDA',
                    value: '${r.eda.toStringAsFixed(1)} µS',
                    subtitle: 'Normal range',
                  )),
                ]),
              ]),
            ),
    );
  }
}

class _SensorCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title, value, unit, status;
  final List<double> trend;

  const _SensorCard({required this.icon, required this.color, required this.title, required this.value, required this.unit, required this.trend, required this.status});

  @override
  Widget build(BuildContext context) {
    final spots = trend.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value)).toList();
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Row(children: [
        Container(
          width: 52, height: 52,
          decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
          child: Icon(icon, color: color, size: 26),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(value, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppTheme.textPrimary)),
            const SizedBox(width: 4),
            Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(unit, style: TextStyle(fontSize: 14, color: color, fontWeight: FontWeight.w600))),
          ]),
          Text(status, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w500)),
        ])),
        const SizedBox(width: 12),
        SizedBox(
          width: 80, height: 50,
          child: LineChart(LineChartData(
            gridData: const FlGridData(show: false),
            titlesData: const FlTitlesData(show: false),
            borderData: FlBorderData(show: false),
            lineBarsData: [LineChartBarData(
              spots: spots,
              isCurved: true,
              color: color,
              barWidth: 2,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(show: true, color: color.withValues(alpha: 0.1)),
            )],
          )),
        ),
      ]),
    );
  }
}

class _SmallCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title, value;
  final String? subtitle;

  const _SmallCard({required this.icon, required this.color, required this.title, required this.value, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 8),
        Text(title, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
        if (subtitle != null) Text(subtitle!, style: TextStyle(fontSize: 11, color: color)),
      ]),
    );
  }
}
