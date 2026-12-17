import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/common/app_state.dart';
import '../../core/billing/purchase_service.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final appState = context.watch<AppState>();
    final purchase = context.watch<PurchaseService>();

    return Scaffold(
      appBar: AppBar(
        title: Text('AudioForge',
            style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
        actions: [
          if (!purchase.isPro)
            TextButton(
              onPressed: () {},
              child: Text('Pro',
                  style: GoogleFonts.inter(
                      color: AppColors.forgeTeal, fontWeight: FontWeight.w700)),
            ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.audio_file_rounded, size: 64, color: AppColors.forgeTeal),
            const SizedBox(height: 16),
            Text('No audio files yet',
                style: GoogleFonts.inter(
                    fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text('Tap the button below to pick an audio file',
                style: GoogleFonts.inter(
                    fontSize: 14, color: scheme.secondary)),
            const SizedBox(height: 8),
            if (!purchase.isPro)
              Text(
                '${appState.dailyOps} / ${AppState.freeDailyLimit} exports used today',
                style: GoogleFonts.inter(
                    fontSize: 12, color: AppColors.forgeTeal),
              ),
          ],
        ),
      ),
    );
  }
}
