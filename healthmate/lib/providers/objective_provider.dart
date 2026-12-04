import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/objective_session.dart';
import '../models/objective_status.dart';
import '../models/objective_analysis.dart';
import '../models/objective_packet.dart';
import '../repositories/objective_repository.dart';
import '../core/constants/app_constants.dart';

// Rolling window durations in seconds per signal.
const _kEcgWindowS = 10;
const _kPpgWindowS = 10;
const _kGsrWindowS = 30;
const _kImuWindowS = 10;
const _kTempWindowS = 60;

class SignalPoint {
  final double tMs; // plot time in ms
  final double value;
  final bool breakBefore; // true = discontinuity before this point

  const SignalPoint(this.tMs, this.value, {this.breakBefore = false});
}

class ObjectiveProvider extends ChangeNotifier {
  final ObjectiveRepository _repo;

  ObjectiveProvider(this._repo) {
    _repo.packets.listen(_onPacket);
    _repo.errors.listen(_onError);
    _repo.analysisUpdates.listen((w) {
      latestAnalysis = w;
      notifyListeners();
    });
  }

  ObjectiveRepository get repository => _repo;

  ObjectiveStatus? status;

  /// Most recent 10 s feature-extraction result pushed over the live socket.
  AnalysisWindowResult? latestAnalysis;
  ObjectiveSession? activeSession;
  List<ObjectiveSession> sessionHistory = [];

  bool loadingStatus = false;
  bool loadingSession = false;
  String? error;

  // Live signal buffers
  final List<SignalPoint> ecgPoints = [];
  final List<SignalPoint> ppgRedPoints = [];
  final List<SignalPoint> ppgIrPoints = [];
  final List<SignalPoint> gsrPoints = [];
  final List<SignalPoint> imuPoints = [];
  final List<SignalPoint> tempPoints = [];

  // For gap detection
  String? _lastBootId;
  String? _lastEpochId;
  int _lastSeq = -1;

  // Status polling
  Timer? _pollTimer;

  // ─── Public API ──────────────────────────────────────────────────

  Future<void> refreshStatus() async {
    loadingStatus = true;
    error = null;
    notifyListeners();
    try {
      status = await _repo.getStatus();
      // If backend shows an active session but we don't know about it, attach.
      if (status!.session != null && status!.session!.isActive) {
        activeSession ??= status!.session;
      }
    } catch (e) {
      error = 'Cannot reach backend: $e';
    } finally {
      loadingStatus = false;
      notifyListeners();
    }
  }

  Future<void> startSession() async {
    loadingSession = true;
    error = null;
    notifyListeners();
    try {
      final session = await _repo.startSession(objectiveDeviceId);
      activeSession = session;
      _resetBuffers();
      _repo.connectLive(session.sessionId);
      _startPolling();
    } catch (e) {
      error = e.toString();
    } finally {
      loadingSession = false;
      notifyListeners();
    }
  }

  Future<void> stopSession() async {
    final sid = activeSession?.sessionId;
    if (sid == null) return;
    loadingSession = true;
    error = null;
    notifyListeners();
    try {
      final stopped = await _repo.stopSession(sid);
      activeSession = stopped;
      _repo.disconnectLive();
      _stopPolling();
      await refreshStatus();
      await loadSessionHistory();
    } catch (e) {
      error = e.toString();
    } finally {
      loadingSession = false;
      notifyListeners();
    }
  }

  Future<void> loadSessionHistory() async {
    try {
      sessionHistory = await _repo.getSessions();
      notifyListeners();
    } catch (_) {}
  }

  void startMonitoring() {
    refreshStatus().then((_) {
      // If there's already an active session from status, connect to it.
      if (activeSession != null && activeSession!.isActive) {
        _repo.connectLive(activeSession!.sessionId);
        _startPolling();
      }
    });
    loadSessionHistory();
  }

  void stopMonitoring() {
    _repo.disconnectLive();
    _stopPolling();
  }

  // ─── Private ─────────────────────────────────────────────────────

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) => refreshStatus());
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  void _resetBuffers() {
    latestAnalysis = null;
    ecgPoints.clear();
    ppgRedPoints.clear();
    ppgIrPoints.clear();
    gsrPoints.clear();
    imuPoints.clear();
    tempPoints.clear();
    _lastBootId = null;
    _lastEpochId = null;
    _lastSeq = -1;
  }

  void _onPacket(ObjectivePacket pkt) {
    final bootChanged = _lastBootId != null && pkt.bootId != _lastBootId;
    final epochChanged = _lastEpochId != null && pkt.epochId != _lastEpochId;
    final seqGap = _lastSeq >= 0 && pkt.raw.seq > _lastSeq + 1;
    final discontinuity = pkt.hasGap || bootChanged || epochChanged || seqGap;

    _lastBootId = pkt.bootId;
    _lastEpochId = pkt.epochId;
    _lastSeq = pkt.raw.seq;

    bool firstOfPacket = true;

    for (final s in pkt.raw.ecg) {
      if (!s.leadsOff) {
        final t = pkt.plotT0Ms + s.dtUs / 1000.0;
        ecgPoints.add(SignalPoint(t, s.adc.toDouble(),
            breakBefore: firstOfPacket && discontinuity));
        firstOfPacket = false;
      }
    }
    _trim(ecgPoints, _kEcgWindowS);

    firstOfPacket = true;
    for (final s in pkt.raw.ppg) {
      final t = pkt.plotT0Ms + s.dtUs / 1000.0;
      ppgRedPoints.add(SignalPoint(t, s.red.toDouble(),
          breakBefore: firstOfPacket && discontinuity));
      ppgIrPoints.add(SignalPoint(t, s.ir.toDouble(),
          breakBefore: firstOfPacket && discontinuity));
      firstOfPacket = false;
    }
    _trim(ppgRedPoints, _kPpgWindowS);
    _trim(ppgIrPoints, _kPpgWindowS);

    firstOfPacket = true;
    for (final s in pkt.raw.gsr) {
      final t = pkt.plotT0Ms + s.dtUs / 1000.0;
      gsrPoints.add(SignalPoint(t, s.raw.toDouble(),
          breakBefore: firstOfPacket && discontinuity));
      firstOfPacket = false;
    }
    _trim(gsrPoints, _kGsrWindowS);

    firstOfPacket = true;
    for (final s in pkt.raw.imu) {
      final t = pkt.plotT0Ms + s.dtUs / 1000.0;
      imuPoints.add(SignalPoint(t, s.magnitude,
          breakBefore: firstOfPacket && discontinuity));
      firstOfPacket = false;
    }
    _trim(imuPoints, _kImuWindowS);

    firstOfPacket = true;
    for (final s in pkt.raw.temp) {
      final t = pkt.plotT0Ms + s.dtUs / 1000.0;
      tempPoints.add(SignalPoint(t, s.celsius,
          breakBefore: firstOfPacket && discontinuity));
      firstOfPacket = false;
    }
    _trim(tempPoints, _kTempWindowS);

    notifyListeners();
  }

  void _trim(List<SignalPoint> buf, int windowS) {
    if (buf.isEmpty) return;
    final cutoff = buf.last.tMs - windowS * 1000.0;
    buf.removeWhere((p) => p.tMs < cutoff);
  }

  void _onError(String msg) {
    error = msg;
    notifyListeners();
  }

  @override
  void dispose() {
    _stopPolling();
    _repo.dispose();
    super.dispose();
  }
}
