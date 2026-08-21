class EEGRecord {
  final String id;
  final String patientId;
  final DateTime recordedAt;
  final int durationSeconds;
  final int channelCount;
  final String signalQuality;
  final List<EEGChannel> channels;
  final EEGFrequencyBands? frequencyBands;
  final EEGAIAnalysis? aiAnalysis;
  final ConnectivityMatrix? connectivity;

  const EEGRecord({
    required this.id,
    required this.patientId,
    required this.recordedAt,
    required this.durationSeconds,
    required this.channelCount,
    required this.signalQuality,
    required this.channels,
    this.frequencyBands,
    this.aiAnalysis,
    this.connectivity,
  });
}

class EEGChannel {
  final String name;
  final List<double> samples;

  const EEGChannel({required this.name, required this.samples});
}

class EEGFrequencyBands {
  final double delta;
  final double theta;
  final double alpha;
  final double beta;
  final double gamma;

  const EEGFrequencyBands({
    required this.delta,
    required this.theta,
    required this.alpha,
    required this.beta,
    required this.gamma,
  });
}

class EEGAIAnalysis {
  final String cnnLstmClassification;
  final double cnnLstmConfidence;
  final String transformerClassification;
  final double transformerConfidence;
  final String interpretation;

  const EEGAIAnalysis({
    required this.cnnLstmClassification,
    required this.cnnLstmConfidence,
    required this.transformerClassification,
    required this.transformerConfidence,
    required this.interpretation,
  });
}

class ConnectivityMatrix {
  final List<List<double>> matrix;
  final List<String> channelNames;
  final double averageConnectivity;
  final List<String> strongestConnections;

  const ConnectivityMatrix({
    required this.matrix,
    required this.channelNames,
    required this.averageConnectivity,
    required this.strongestConnections,
  });
}

class BrainNetworkMetrics {
  final double networkDensity;
  final double averageDegree;
  final double clusteringCoefficient;
  final List<ChannelImportance> importantChannels;

  const BrainNetworkMetrics({
    required this.networkDensity,
    required this.averageDegree,
    required this.clusteringCoefficient,
    required this.importantChannels,
  });
}

class ChannelImportance {
  final String channelName;
  final double score;
  final String role;

  const ChannelImportance({
    required this.channelName,
    required this.score,
    required this.role,
  });
}
