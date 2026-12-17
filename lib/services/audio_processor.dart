import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

class ProcessResult {
  final String outputPath;
  final int sourceSizeBytes;
  final int outputSizeBytes;

  const ProcessResult({
    required this.outputPath,
    required this.sourceSizeBytes,
    required this.outputSizeBytes,
  });
}

class AudioProcessor {
  static const _ch =
      MethodChannel('com.forgelinelabs.audioforge/audio_processor');

  static Future<int> getDurationMs(String path) async {
    final ms = await _ch.invokeMethod<int>('getDuration', {'path': path});
    return ms ?? 0;
  }

  static Future<String> _outputPath() async {
    final dir = await getApplicationDocumentsDirectory();
    return p.join(dir.path, 'audioforge_jobs', '${const Uuid().v4()}.m4a');
  }

  static Future<ProcessResult> compress({
    required String sourcePath,
    required int bitrateKbps,
  }) =>
      _invoke(sourcePath: sourcePath, operation: 'compress', bitrateKbps: bitrateKbps);

  static Future<ProcessResult> convert({
    required String sourcePath,
    required int bitrateKbps,
  }) =>
      _invoke(sourcePath: sourcePath, operation: 'convert', bitrateKbps: bitrateKbps);

  static Future<ProcessResult> trim({
    required String sourcePath,
    required int startMs,
    required int endMs,
    int bitrateKbps = 128,
  }) =>
      _invoke(
        sourcePath: sourcePath,
        operation: 'trim',
        bitrateKbps: bitrateKbps,
        trimStartMs: startMs,
        trimEndMs: endMs,
      );

  static Future<ProcessResult> changeSpeed({
    required String sourcePath,
    required double speedFactor,
    int bitrateKbps = 128,
  }) =>
      _invoke(
        sourcePath: sourcePath,
        operation: 'speed',
        bitrateKbps: bitrateKbps,
        speedFactor: speedFactor,
      );

  static Future<String?> saveToMusic(String path) async {
    final fileName = path.split('/').last;
    final uri = await _ch.invokeMethod<String>('saveToMusic', {
      'path': path,
      'displayName': fileName,
    });
    return uri;
  }

  static Future<ProcessResult> _invoke({
    required String sourcePath,
    required String operation,
    int bitrateKbps = 128,
    int? trimStartMs,
    int? trimEndMs,
    double? speedFactor,
  }) async {
    final out = await _outputPath();
    final args = <String, dynamic>{
      'sourcePath': sourcePath,
      'outputPath': out,
      'operation': operation,
      'bitrateKbps': bitrateKbps,
    };
    if (trimStartMs != null) args['trimStartMs'] = trimStartMs;
    if (trimEndMs   != null) args['trimEndMs']   = trimEndMs;
    if (speedFactor != null) args['speedFactor'] = speedFactor;
    final r =
        await _ch.invokeMethod<Map<dynamic, dynamic>>('processAudio', args);
    final m = r!;
    return ProcessResult(
      outputPath: out,
      sourceSizeBytes: (m['sourceSizeBytes'] as num).toInt(),
      outputSizeBytes: (m['outputSizeBytes'] as num).toInt(),
    );
  }
}
