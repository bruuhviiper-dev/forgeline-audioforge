import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/theme/app_colors.dart';
import '../../data/audio_job.dart';

class ResultScreen extends StatelessWidget {
  final AudioJob job;
  const ResultScreen({super.key, required this.job});

  String _sizeLabel() {
    final src = job.sourceSizeBytes;
    final out = job.outputSizeBytes;
    if (src == null || out == null) return '';
    final srcMb = (src / 1024 / 1024).toStringAsFixed(1);
    final outMb = (out / 1024 / 1024).toStringAsFixed(1);
    if (src > 0) {
      final saved = ((1 - out / src) * 100).round();
      return '${srcMb}MB → ${outMb}MB · saved $saved%';
    }
    return '${outMb}MB';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fileName =
        (job.outputPath ?? job.sourcePath).split('/').last;
    final outputExists =
        job.outputPath != null && File(job.outputPath!).existsSync();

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
                color: job.status == 'done'
                    ? AppColors.forgeTealLight
                    : scheme.errorContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                job.status == 'done'
                    ? Icons.check_circle_rounded
                    : Icons.error_rounded,
                size: 40,
                color: job.status == 'done'
                    ? AppColors.forgeTeal
                    : scheme.error,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              job.status == 'done' ? 'Done!' : 'Processing failed',
              style: GoogleFonts.inter(
                  fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              fileName,
              style: GoogleFonts.inter(fontSize: 14, color: scheme.secondary),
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
                onPressed: () => Share.shareXFiles([XFile(job.outputPath!)]),
                icon: const Icon(Icons.share_rounded),
                label: const Text('Share'),
                style: FilledButton.styleFrom(
                    backgroundColor: AppColors.forgeTeal),
              ),
              const SizedBox(height: 12),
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
