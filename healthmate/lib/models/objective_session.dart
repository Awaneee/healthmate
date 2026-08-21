class ObjectiveSession {
  final String sessionId;
  final String deviceId;
  final String status; // WAITING | LIVE | DISCONNECTED | COMPLETED
  final int createdAtMs;
  final int updatedAtMs;
  final int? completedAtMs;

  const ObjectiveSession({
    required this.sessionId,
    required this.deviceId,
    required this.status,
    required this.createdAtMs,
    required this.updatedAtMs,
    this.completedAtMs,
  });

  factory ObjectiveSession.fromJson(Map<String, dynamic> j) => ObjectiveSession(
        sessionId: j['session_id'] as String,
        deviceId: j['device_id'] as String,
        status: j['status'] as String,
        createdAtMs: j['created_at_ms'] as int,
        updatedAtMs: j['updated_at_ms'] as int,
        completedAtMs: j['completed_at_ms'] as int?,
      );

  bool get isActive => status == 'WAITING' || status == 'LIVE' || status == 'DISCONNECTED';
}
