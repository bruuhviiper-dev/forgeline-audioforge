import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/billing/purchase_service.dart';
import '../../core/theme/app_colors.dart';

class PaywallScreen extends StatelessWidget {
  const PaywallScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final purchase = context.watch<PurchaseService>();
    final scheme = Theme.of(context).colorScheme;
    final annualProduct = purchase.products.where((p) => p.id.contains('annual')).isEmpty
        ? null
        : purchase.products.firstWhere((p) => p.id.contains('annual'));

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => context.pop(),
        ),
        title: const Text('AudioForge Pro'),
        backgroundColor: Colors.transparent,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppColors.forgeTeal,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(Icons.audio_file_rounded,
                    color: Colors.white, size: 36),
              ),
              const SizedBox(height: 20),
              Text('Unlock AudioForge Pro',
                  style: GoogleFonts.inter(
                      fontSize: 24, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(
                'Remove the daily limit and unlock every format and feature.',
                style: GoogleFonts.inter(
                    fontSize: 15,
                    color: scheme.secondary,
                    height: 1.5),
              ),
              const SizedBox(height: 24),
              _ProBenefit(icon: Icons.all_inclusive_rounded,
                  text: 'Unlimited exports — no daily cap'),
              _ProBenefit(icon: Icons.music_note_rounded,
                  text: 'Premium formats: FLAC & OGG'),
              _ProBenefit(icon: Icons.layers_rounded,
                  text: 'Batch process multiple files'),
              _ProBenefit(icon: Icons.wifi_off_rounded,
                  text: '100% offline — files never leave your device'),
              const Spacer(),
              if (purchase.products.isEmpty) ...[
                Text(
                  'Connect to the internet to load pricing.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                      fontSize: 13, color: scheme.secondary),
                ),
              ] else ...[
                if (annualProduct != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: AppColors.forgeTeal.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.forgeTeal.withValues(alpha: 0.4)),
                    ),
                    child: Text(
                      '7-day free trial, then ${annualProduct.price}/year. Cancel anytime in Google Play before the trial ends.',
                      style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.forgeTeal),
                      textAlign: TextAlign.center,
                    ),
                  ),
                for (final p in purchase.products)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: FilledButton(
                      onPressed: () => purchase.purchase(p),
                      style: FilledButton.styleFrom(
                          backgroundColor: AppColors.forgeTeal),
                      child: Text(
                        '${p.title} — ${p.price}',
                        style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => purchase.restore(),
                child: Text('Restore purchases',
                    style: GoogleFonts.inter(color: scheme.secondary)),
              ),
              Text(
                'Subscription auto-renews. Cancel anytime in Google Play.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                    fontSize: 11, color: scheme.secondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProBenefit extends StatelessWidget {
  final IconData icon;
  final String text;
  const _ProBenefit({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Icon(icon, color: AppColors.forgeTeal, size: 20),
        const SizedBox(width: 12),
        Expanded(
            child: Text(text,
                style: GoogleFonts.inter(fontSize: 14,
                    color: Theme.of(context).colorScheme.onSurface))),
      ]),
    );
  }
}
