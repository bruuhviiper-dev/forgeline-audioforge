import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../core/billing/purchase_service.dart';
import '../../core/common/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../data/audio_db.dart';
import '../../data/audio_job.dart';
import '../../services/audio_processor.dart';

class EditorScreen extends StatefulWidget {
  final String sourcePath;
  const EditorScreen({super.key, required this.sourcePath});

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  String _op = 'compress';
  int _bitrateKbps = 128;
  double _trimStartSec = 0;
  double _trimEndSec = 0;
  double _speedFactor = 1.0;
  int _durationMs = 0;
  bool _loadingDuration = true;
  bool _processing = false;

  static const _bitrateOptions = [32, 64, 96, 128, 192, 256, 320];
  static const _speedOptions = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];

  @override
  void initState() {
    super.initState();
    _loadDuration();
  }

  Future<void> _loadDuration() async {
    final ms = await AudioProcessor.getDurationMs(widget.sourcePath);
    if (mounted) {
      setState(() {
        _durationMs = ms;
        _trimEndSec = ms / 1000.0;
        _loadingDuration = false;
      });
    }
  }

  String _fmtTime(double sec) {
    final m = sec ~/ 60;
    final s = (sec % 60).toInt();
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  String _fileName() => widget.sourcePath.split('/').last;

  Future<void> _process() async {
    final appState = context.read<AppState>();
    final isPro = context.read<PurchaseService>().isPro;

    if (!appState.canExport && !isPro) {
      context.push('/paywall');
      return;
    }

    setState(() => _processing = true);

    final jobId = const Uuid().v4();
    final pendingJob = AudioJob(
      id: jobId,
      sourcePath: widget.sourcePath,
      operation: _op,
      outputFormat: 'aac',
      bitrateKbps: _bitrateKbps,
      trimStart: _op == 'trim' ? _trimStartSec : null,
      trimEnd: _op == 'trim' ? _trimEndSec : null,
      speedFactor: _op == 'speed' ? _speedFactor : null,
      createdAt: DateTime.now(),
      status: 'pending',
      sourceSizeBytes: File(widget.sourcePath).existsSync()
          ? File(widget.sourcePath).lengthSync()
          : null,
    );
    await AudioDb.insert(pendingJob);

    AudioJob finalJob;
    try {
      final result = await _doProcess();
      finalJob = pendingJob.copyWith(
        status: 'done',
        outputPath: result.outputPath,
        sourceSizeBytes: result.sourceSizeBytes,
        outputSizeBytes: result.outputSizeBytes,
      );
      appState.incrementOps();
    } on PlatformException catch (e) {
      finalJob = pendingJob.copyWith(status: 'error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.message}')),
        );
      }
    } catch (e) {
      finalJob = pendingJob.copyWith(status: 'error');
    }

    await AudioDb.update(finalJob);

    if (mounted) {
      setState(() => _processing = false);
      context.pushReplacement('/result', extra: finalJob);
    }
  }

  Future<ProcessResult> _doProcess() {
    switch (_op) {
      case 'compress':
        return AudioProcessor.compress(
            sourcePath: widget.sourcePath, bitrateKbps: _bitrateKbps);
      case 'convert':
        return AudioProcessor.convert(
            sourcePath: widget.sourcePath, bitrateKbps: _bitrateKbps);
      case 'trim':
        return AudioProcessor.trim(
          sourcePath: widget.sourcePath,
          startMs: (_trimStartSec * 1000).toInt(),
          endMs: (_trimEndSec * 1000).toInt(),
          bitrateKbps: _bitrateKbps,
        );
      case 'speed':
        return AudioProcessor.changeSpeed(
          sourcePath: widget.sourcePath,
          speedFactor: _speedFactor,
          bitrateKbps: _bitrateKbps,
        );
      default:
        return AudioProcessor.compress(
            sourcePath: widget.sourcePath, bitrateKbps: _bitrateKbps);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('Edit Audio',
            style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
            children: [
              _FileCard(fileName: _fileName(), scheme: scheme),
              const SizedBox(height: 20),
              Text('Operation',
                  style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: scheme.secondary)),
              const SizedBox(height: 8),
              _OperationChips(
                selected: _op,
                onSelect: (op) => setState(() => _op = op),
              ),
              const SizedBox(height: 20),
              Text('Settings',
                  style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: scheme.secondary)),
              const SizedBox(height: 8),
              _paramsWidget(scheme),
            ],
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: FilledButton.icon(
              onPressed: _processing ? null : _process,
              icon: _processing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  : const Icon(Icons.play_arrow_rounded),
              label:
                  Text(_processing ? 'Processing…' : 'Process'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.forgeTeal,
                minimumSize: const Size.fromHeight(52),
                textStyle: GoogleFonts.inter(
                    fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _paramsWidget(ColorScheme scheme) {
    switch (_op) {
      case 'compress':
      case 'convert':
        return _BitrateSelector(
          value: _bitrateKbps,
          options: _bitrateOptions,
          onChanged: (v) => setState(() => _bitrateKbps = v),
          scheme: scheme,
        );
      case 'trim':
        if (_loadingDuration) {
          return const Center(
              child: Padding(
            padding: EdgeInsets.all(24),
            child: CircularProgressIndicator(),
          ));
        }
        return _TrimSlider(
          durationSec: _durationMs / 1000.0,
          startSec: _trimStartSec,
          endSec: _trimEndSec,
          onChanged: (start, end) => setState(() {
            _trimStartSec = start;
            _trimEndSec = end;
          }),
          fmtTime: _fmtTime,
          scheme: scheme,
        );
      case 'speed':
        return _SpeedSelector(
          value: _speedFactor,
          options: _speedOptions,
          onChanged: (v) => setState(() => _speedFactor = v),
          scheme: scheme,
        );
      default:
        return const SizedBox.shrink();
    }
  }
}

// ── sub-widgets ────────────────────────────────────────────────────────────────

class _FileCard extends StatelessWidget {
  final String fileName;
  final ColorScheme scheme;
  const _FileCard({required this.fileName, required this.scheme});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.forgeTealLight,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.audio_file_rounded,
                color: AppColors.forgeTeal),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              fileName,
              style: GoogleFonts.inter(
                  fontSize: 14, fontWeight: FontWeight.w500),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _OperationChips extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onSelect;
  const _OperationChips({required this.selected, required this.onSelect});

  static const _ops = [
    ('compress', 'Compress', Icons.compress_rounded),
    ('convert',  'Convert',  Icons.swap_horiz_rounded),
    ('trim',     'Trim',     Icons.content_cut_rounded),
    ('speed',    'Speed',    Icons.speed_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      children: _ops.map((o) {
        final isSelected = selected == o.$1;
        return FilterChip(
          label: Text(o.$2),
          avatar: Icon(o.$3, size: 16),
          selected: isSelected,
          onSelected: (_) => onSelect(o.$1),
          selectedColor: AppColors.forgeTealLight,
          checkmarkColor: AppColors.forgeTealDark,
          labelStyle: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: isSelected
                ? AppColors.forgeTealDark
                : Theme.of(context).colorScheme.onSurface,
          ),
        );
      }).toList(),
    );
  }
}

class _BitrateSelector extends StatelessWidget {
  final int value;
  final List<int> options;
  final ValueChanged<int> onChanged;
  final ColorScheme scheme;
  const _BitrateSelector(
      {required this.value,
      required this.options,
      required this.onChanged,
      required this.scheme});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Target Bitrate: ${value}kbps',
          style: GoogleFonts.inter(
              fontSize: 15, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: options.map((kbps) {
            final sel = kbps == value;
            return ChoiceChip(
              label: Text('${kbps}k'),
              selected: sel,
              onSelected: (_) => onChanged(kbps),
              selectedColor: AppColors.forgeTeal,
              labelStyle: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: sel ? Colors.white : scheme.onSurface,
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 8),
        Text(
          '128kbps is a good balance of quality and size.\n'
          'Output format: AAC (.m4a)',
          style: GoogleFonts.inter(fontSize: 12, color: scheme.secondary),
        ),
      ],
    );
  }
}

class _TrimSlider extends StatelessWidget {
  final double durationSec;
  final double startSec;
  final double endSec;
  final void Function(double start, double end) onChanged;
  final String Function(double) fmtTime;
  final ColorScheme scheme;

  const _TrimSlider({
    required this.durationSec,
    required this.startSec,
    required this.endSec,
    required this.onChanged,
    required this.fmtTime,
    required this.scheme,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Start: ${fmtTime(startSec)}',
                style: GoogleFonts.inter(
                    fontSize: 14, fontWeight: FontWeight.w600)),
            Text('End: ${fmtTime(endSec)}',
                style: GoogleFonts.inter(
                    fontSize: 14, fontWeight: FontWeight.w600)),
          ],
        ),
        const SizedBox(height: 4),
        SliderTheme(
          data: SliderThemeData(
            activeTrackColor: AppColors.forgeTeal,
            thumbColor: AppColors.forgeTeal,
            overlayColor: AppColors.forgeTeal.withAlpha(30),
            inactiveTrackColor: scheme.outlineVariant,
          ),
          child: RangeSlider(
            values: RangeValues(startSec, endSec),
            min: 0,
            max: durationSec > 0 ? durationSec : 1,
            onChanged: (v) => onChanged(v.start, v.end),
          ),
        ),
        Text(
          'Duration selected: ${fmtTime(endSec - startSec)} '
          '/ ${fmtTime(durationSec)}',
          style: GoogleFonts.inter(fontSize: 12, color: scheme.secondary),
        ),
      ],
    );
  }
}

class _SpeedSelector extends StatelessWidget {
  final double value;
  final List<double> options;
  final ValueChanged<double> onChanged;
  final ColorScheme scheme;
  const _SpeedSelector(
      {required this.value,
      required this.options,
      required this.onChanged,
      required this.scheme});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Speed: ${value}x',
          style: GoogleFonts.inter(
              fontSize: 15, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: options.map((s) {
            final sel = s == value;
            return ChoiceChip(
              label: Text('${s}x'),
              selected: sel,
              onSelected: (_) => onChanged(s),
              selectedColor: AppColors.forgeTeal,
              labelStyle: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: sel ? Colors.white : scheme.onSurface,
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 8),
        Text(
          'Note: speed change also affects pitch.',
          style: GoogleFonts.inter(fontSize: 12, color: scheme.secondary),
        ),
      ],
    );
  }
}
