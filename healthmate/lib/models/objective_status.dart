import 'objective_session.dart';

class ObjectiveStatus {
  final String configuredDeviceId;
  final bool deviceConnected;
  final int deviceConnectedClients;
  final ObjectiveSession? session;
  final int acceptedPackets;
  final int sequenceGaps;
  final int invalidPackets;
  final int duplicatePackets;
  final int persistedPackets;
  final bool storageHealthy;
  final bool storageDegraded;
  final int liveConnectedClients;

  const ObjectiveStatus({
    required this.configuredDeviceId,
    required this.deviceConnected,
    required this.deviceConnectedClients,
    this.session,
    required this.acceptedPackets,
    required this.sequenceGaps,
    required this.invalidPackets,
    required this.duplicatePackets,
    required this.persistedPackets,
    required this.storageHealthy,
    required this.storageDegraded,
    required this.liveConnectedClients,
  });

  factory ObjectiveStatus.fromJson(Map<String, dynamic> j) {
    final device = j['device'] as Map<String, dynamic>;
    final ingestion = j['ingestion'] as Map<String, dynamic>;
    final storage = j['storage'] as Map<String, dynamic>;
    final live = j['live'] as Map<String, dynamic>;
    final sessionJson = j['session'];

    return ObjectiveStatus(
      configuredDeviceId: j['configured_device_id'] as String? ?? '',
      deviceConnected: device['connected'] as bool? ?? false,
      deviceConnectedClients: device['connected_clients'] as int? ?? 0,
      session: sessionJson != null
          ? ObjectiveSession.fromJson(sessionJson as Map<String, dynamic>)
          : null,
      acceptedPackets: ingestion['accepted_packets'] as int? ?? 0,
      sequenceGaps: ingestion['sequence_gaps'] as int? ?? 0,
      invalidPackets: ingestion['invalid_packets'] as int? ?? 0,
      duplicatePackets: ingestion['duplicate_packets'] as int? ?? 0,
      persistedPackets: storage['persisted_packets'] as int? ?? 0,
      storageHealthy: storage['healthy'] as bool? ?? true,
      storageDegraded: storage['degraded'] as bool? ?? false,
      liveConnectedClients: live['connected_clients'] as int? ?? 0,
    );
  }
}
