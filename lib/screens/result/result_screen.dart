import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/theme/app_colors.dart';
import '../../data/audio_job.dart';
import '../../services/audio_processor.dart';

class ResultScreen extends StatefulWidget {
  final AudioJob job;
  const ResultScreen({super.key, required this.job});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  bool _saving = false;
  bool _saved = false;

  String _sizeLabel() {
    final src = widget.job.sourceSizeBytes;
    final out = widget.job.outputSizeBytes;
    if (src == null || out == null) return '';
    final srcMb = (src / 1024 / 1024).toStringAsFixed(1);
    final outMb = (out / 1024 / 1024).toStringAsFixed(1);
    if (src > 0) {
      final saved = ((1 - out / src) * 100).round();
      return '${srcMb}MB → ${outMb}MB · saved $saved%';
    }
    return '${outMb}MB';
  }

  Future<void> _saveToDevice() async {
    final path = widget.job.outputPath;
    if (path == null) return;
    setState(() => _saving = true);
    try {
      await AudioProcessor.saveToMusic(path);
      if (mounted) {
        setState(() { _saving = false; _saved = true; });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Saved to Music/AudioForge'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } on PlatformException catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Save failed: ${e.message}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fileName =
        (widget.job.outputPath ?? widget.job.sourcePath).split('/').last;
    final outputExists = widget.job.outputPath != null &&
        File(widget.job.outputPath!).existsSync();

    return Scaffold(
      appBar: AppBar(title: const Text('Result')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 16),
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: widget.job.status == 'done'
                    ? AppColors.forgeTealLight
                    : scheme.errorContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                widget.job.status == 'done'
                    ? Icons.check_circle_rounded
                    : Icons.error_rounded,
                size: 40,
                color: widget.job.status == 'done'
                    ? AppColors.forgeTeal
                    : scheme.error,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              widget.job.status == 'done' ? 'Done!' : 'Processing failed',
              style: GoogleFonts.inter(
                  fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              fileName,
              style:
                  GoogleFonts.inter(fontSize: 14, color: scheme.secondary),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (_sizeLabel().isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                _sizeLabel(),
                style: GoogleFonts.inter(
                    fontSize: 13,
                    color: AppColors.forgeTeal,
                    fontWeight: FontWeight.w600),
              ),
            ],
            const Spacer(),
            if (outputExists) ...[
              FilledButton.icon(
                onPressed: _saving
                    ? null
                    : () => Share.shareXFiles([XFile(widget.job.outputPath!)]),
                icon: const Icon(Icons.share_rounded),
                label: const Text('Share'),
                style: FilledButton.styleFrom(
                    backgroundColor: AppColors.forgeTeal,
                    minimumSize: const Size.fromHeight(48)),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _saving || _saved ? null : _saveToDevice,
                icon: _saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child:
                            CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(_saved
                        ? Icons.check_rounded
                        : Icons.download_rounded),
                label: Text(_saved
                    ? 'Saved to Music'
                    : _saving
                        ? 'Saving…'
                        : 'Save to Device'),
                style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48)),
              ),
              const SizedBox(height: 10),
            ],
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Back to History'),
            ),
          ],
        ),
      ),
    );
  }
}
