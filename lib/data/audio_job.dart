class AudioJob {
  final String id;
  final String sourcePath;
  final String? outputPath;
  final String operation;   // compress | convert | trim | speed
  final String outputFormat; // mp3 | aac | ogg | flac
  final int? bitrateKbps;   // target bitrate for compress/convert
  final double? trimStart;  // seconds
  final double? trimEnd;    // seconds
  final double? speedFactor; // 0.5 – 2.0
  final DateTime createdAt;
  final String status;        // pending | done | error
  final int? outputSizeBytes;
  final int? sourceSizeBytes;

  const AudioJob({
    required this.id,
    required this.sourcePath,
    this.outputPath,
    required this.operation,
    this.outputFormat = 'mp3',
    this.bitrateKbps,
    this.trimStart,
    this.trimEnd,
    this.speedFactor,
    required this.createdAt,
    this.status = 'pending',
    this.outputSizeBytes,
    this.sourceSizeBytes,
  });

  AudioJob copyWith({
    String? status,
    String? outputPath,
    int? outputSizeBytes,
    int? sourceSizeBytes,
  }) {
    return AudioJob(
      id: id,
      sourcePath: sourcePath,
      outputPath: outputPath ?? this.outputPath,
      operation: operation,
      outputFormat: outputFormat,
      bitrateKbps: bitrateKbps,
      trimStart: trimStart,
      trimEnd: trimEnd,
      speedFactor: speedFactor,
      createdAt: createdAt,
      status: status ?? this.status,
      outputSizeBytes: outputSizeBytes ?? this.outputSizeBytes,
      sourceSizeBytes: sourceSizeBytes ?? this.sourceSizeBytes,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'source_path': sourcePath,
    'output_path': outputPath,
    'operation': operation,
    'output_format': outputFormat,
    'bitrate_kbps': bitrateKbps,
    'trim_start': trimStart,
    'trim_end': trimEnd,
    'speed_factor': speedFactor,
    'created_at': createdAt.millisecondsSinceEpoch,
    'status': status,
    'output_size_bytes': outputSizeBytes,
    'source_size_bytes': sourceSizeBytes,
  };

  factory AudioJob.fromMap(Map<String, dynamic> m) => AudioJob(
    id: m['id'] as String,
    sourcePath: m['source_path'] as String,
    outputPath: m['output_path'] as String?,
    operation: m['operation'] as String,
    outputFormat: (m['output_format'] as String?) ?? 'mp3',
    bitrateKbps: m['bitrate_kbps'] as int?,
    trimStart: (m['trim_start'] as num?)?.toDouble(),
    trimEnd: (m['trim_end'] as num?)?.toDouble(),
    speedFactor: (m['speed_factor'] as num?)?.toDouble(),
    createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
    status: (m['status'] as String?) ?? 'pending',
    outputSizeBytes: m['output_size_bytes'] as int?,
    sourceSizeBytes: m['source_size_bytes'] as int?,
  );
}
