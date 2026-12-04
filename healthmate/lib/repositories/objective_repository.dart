import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models/objective_session.dart';
import '../models/objective_status.dart';
import '../models/objective_packet.dart';
import '../models/objective_analysis.dart';
import '../core/constants/app_constants.dart';

class ObjectiveRepository {
  final String _httpBase;
  final String _wsBase;

  WebSocketChannel? _liveChannel;
  StreamSubscription? _liveSub;
  final _packetController = StreamController<ObjectivePacket>.broadcast();
  final _errorController = StreamController<String>.broadcast();
  final _analysisController = StreamController<AnalysisWindowResult>.broadcast();

  ObjectiveRepository({
    String? httpBase,
    String? wsBase,
  })  : _httpBase = httpBase ?? objectiveHttpBase,
        _wsBase = wsBase ?? objectiveWsBase;

  Stream<ObjectivePacket> get packets => _packetController.stream;
  Stream<String> get errors => _errorController.stream;
  Stream<AnalysisWindowResult> get analysisUpdates => _analysisController.stream;

  Future<ObjectiveStatus> getStatus() async {
    final resp = await http
        .get(Uri.parse('$_httpBase/api/objective/status'))
        .timeout(const Duration(seconds: 10));
    if (resp.statusCode != 200) throw Exception('Status ${resp.statusCode}');
    return ObjectiveStatus.fromJson(
        jsonDecode(resp.body) as Map<String, dynamic>);
  }

  Future<ObjectiveSession> startSession(String deviceId) async {
    final resp = await http
        .post(
          Uri.parse('$_httpBase/api/objective/sessions'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'device_id': deviceId}),
        )
        .timeout(const Duration(seconds: 10));
    if (resp.statusCode != 201) {
      throw Exception('Start session failed: ${resp.statusCode} ${resp.body}');
    }
    return ObjectiveSession.fromJson(
        jsonDecode(resp.body) as Map<String, dynamic>);
  }

  Future<ObjectiveSession> stopSession(String sessionId) async {
    final resp = await http
        .post(
          Uri.parse('$_httpBase/api/objective/sessions/$sessionId/stop'),
          headers: {'Content-Type': 'application/json'},
          body: '{}',
        )
        .timeout(const Duration(seconds: 10));
    if (resp.statusCode != 200) {
      throw Exception('Stop session failed: ${resp.statusCode} ${resp.body}');
    }
    return ObjectiveSession.fromJson(
        jsonDecode(resp.body) as Map<String, dynamic>);
  }

  Future<List<ObjectiveSession>> getSessions() async {
    final resp = await http
        .get(Uri.parse('$_httpBase/api/objective/sessions'))
        .timeout(const Duration(seconds: 10));
    if (resp.statusCode != 200) throw Exception('Status ${resp.statusCode}');
    final body = jsonDecode(resp.body) as Map<String, dynamic>;
    final list = body['sessions'] as List<dynamic>;
    return list
        .map((e) => ObjectiveSession.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ReplayManifest> getReplayManifest(String sessionId) async {
    final resp = await http
        .get(Uri.parse('$_httpBase/api/objective/sessions/${Uri.encodeComponent(sessionId)}/replay'))
        .timeout(const Duration(seconds: 15));
    if (resp.statusCode != 200) throw Exception('Replay manifest ${resp.statusCode}');
    final body = jsonDecode(resp.body) as Map<String, dynamic>;
    return ReplayManifest.fromJson(body['timeline'] as Map<String, dynamic>);
  }

  /// Packets whose replay time falls in [fromMs, fromMs + durationMs).
  /// The backend caps a window at 60 s / 1000 packets.
  Future<List<ReplayPacket>> getReplayPackets(String sessionId, double fromMs, double durationMs) async {
    final uri = Uri.parse(
      '$_httpBase/api/objective/sessions/${Uri.encodeComponent(sessionId)}/replay/packets'
      '?from_ms=${fromMs.round()}&duration_ms=${durationMs.round()}',
    );
    final resp = await http.get(uri).timeout(const Duration(seconds: 15));
    if (resp.statusCode != 200) throw Exception('Replay packets ${resp.statusCode}');
    final body = jsonDecode(resp.body) as Map<String, dynamic>;
    return (body['packets'] as List<dynamic>)
        .map((e) => ReplayPacket.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<FinalSessionAnalysis> getFinalAnalysis(String sessionId) async {
    final resp = await http
        .get(Uri.parse('$_httpBase/api/objective/sessions/${Uri.encodeComponent(sessionId)}/final-analysis'))
        .timeout(const Duration(seconds: 15));
    if (resp.statusCode != 200) throw Exception('Final analysis ${resp.statusCode}');
    return FinalSessionAnalysis.fromJson(jsonDecode(resp.body) as Map<String, dynamic>);
  }

  /// 10 s analysis windows overlapping [fromMs, fromMs + durationMs) on the
  /// replay timeline (backend caps a request at 60 s).
  Future<List<AnalysisWindowResult>> getAnalysisWindows(String sessionId, double fromMs, double durationMs) async {
    final uri = Uri.parse(
      '$_httpBase/api/objective/sessions/${Uri.encodeComponent(sessionId)}/analysis'
      '?from_ms=${fromMs.round()}&duration_ms=${durationMs.round()}',
    );
    final resp = await http.get(uri).timeout(const Duration(seconds: 15));
    if (resp.statusCode != 200) throw Exception('Analysis windows ${resp.statusCode}');
    final body = jsonDecode(resp.body) as Map<String, dynamic>;
    return (body['results'] as List<dynamic>? ?? [])
        .map((e) => AnalysisWindowResult.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  void connectLive(String sessionId) {
    disconnectLive();
    final uri = Uri.parse('$_wsBase/ws/objective/live/$sessionId');
    _liveChannel = WebSocketChannel.connect(uri);
    _liveSub = _liveChannel!.stream.listen(
      (raw) {
        try {
          final msg = jsonDecode(raw as String) as Map<String, dynamic>;
          if (msg['type'] == 'packet') {
            final packetJson = msg['packet'] as Map<String, dynamic>;
            _packetController.add(ObjectivePacket.fromJson(packetJson));
          } else if (msg['type'] == 'analysis_update') {
            final result = msg['result'] as Map<String, dynamic>;
            final window = result['window'] as Map<String, dynamic>? ?? {};
            _analysisController.add(AnalysisWindowResult.fromJson({
              'result': result,
              'replay_start_ms': window['start_ms'],
              'replay_end_ms': window['end_ms'],
            }));
          }
        } catch (_) {}
      },
      onError: (e) => _errorController.add(e.toString()),
      onDone: () => _errorController.add('Live WebSocket closed'),
    );
  }

  void disconnectLive() {
    _liveSub?.cancel();
    _liveChannel?.sink.close();
    _liveChannel = null;
    _liveSub = null;
  }

  void dispose() {
    disconnectLive();
    _packetController.close();
    _errorController.close();
  }
}
