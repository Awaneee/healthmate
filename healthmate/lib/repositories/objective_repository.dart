import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models/objective_session.dart';
import '../models/objective_status.dart';
import '../models/objective_packet.dart';
import '../core/constants/app_constants.dart';

class ObjectiveRepository {
  final String _httpBase;
  final String _wsBase;

  WebSocketChannel? _liveChannel;
  StreamSubscription? _liveSub;
  final _packetController = StreamController<ObjectivePacket>.broadcast();
  final _errorController = StreamController<String>.broadcast();

  ObjectiveRepository({
    String httpBase = objectiveHttpBase,
    String wsBase = objectiveWsBase,
  })  : _httpBase = httpBase,
        _wsBase = wsBase;

  Stream<ObjectivePacket> get packets => _packetController.stream;
  Stream<String> get errors => _errorController.stream;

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
