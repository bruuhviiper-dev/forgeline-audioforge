import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/common/app_state.dart';
import '../../core/billing/purchase_service.dart';
import '../../core/theme/app_colors.dart';
import '../../data/audio_job.dart';
import '../../data/audio_db.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<AudioJob> _jobs = [];
  bool _loading = true;
  RouterDelegate<Object>? _delegate;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final newDelegate = GoRouter.of(context).routerDelegate;
    if (newDelegate != _delegate) {
      _delegate?.removeListener(_onRouteChanged);
      _delegate = newDelegate;
      newDelegate.addListener(_onRouteChanged);
    }
  }

  @override
  void dispose() {
    _delegate?.removeListener(_onRouteChanged);
    super.dispose();
  }

  void _onRouteChanged() {
    if (mounted && !_loading) _load();
  }

  Future<void> _load() async {
    final jobs = await AudioDb.recent();
    if (mounted) setState(() { _jobs = jobs; _loading = false; });
  }

  Future<void> _delete(String id) async {
    await AudioDb.delete(id);
    setState(() => _jobs.removeWhere((j) => j.id == id));
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final isPro = context.watch<PurchaseService>().isPro;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('AudioForge',
            style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline_rounded),
            onPressed: () => _showInfo(context),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(
          slivers: [
            if (!isPro)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: _UsageBar(
                    used: appState.dailyOps,
                    total: AppState.freeDailyLimit,
                  ),
                ),
              ),
            if (_loading)
              const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()))
            else if (_jobs.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _EmptyState(scheme: scheme),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) => _JobCard(
                      job: _jobs[i],
                      onDelete: () => _delete(_jobs[i].id),
                      onTap: () => context.push('/result', extra: _jobs[i]),
                    ),
                    childCount: _jobs.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showInfo(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('AudioForge'),
        content: const Text(
          'All audio processing happens 100% on-device using Android\'s native '
          'MediaCodec engine. No files are ever uploaded or shared without your action.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

class _UsageBar extends StatelessWidget {
  final int used;
  final int total;
  const _UsageBar({required this.used, required this.total});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$used / $total free exports today',
                  style: GoogleFonts.inter(
                      fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: total > 0 ? used / total : 0,
                  backgroundColor:
                      Theme.of(context).colorScheme.outlineVariant,
                  valueColor:
                      const AlwaysStoppedAnimation(AppColors.forgeTeal),
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          TextButton(
            onPressed: () => GoRouter.of(context).push('/paywall'),
            child: Text(
              'Upgrade',
              style: GoogleFonts.inter(
                  color: AppColors.forgeTeal, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final ColorScheme scheme;
  const _EmptyState({required this.scheme});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.audio_file_rounded, size: 72, color: scheme.outlineVariant),
        const SizedBox(height: 16),
        Text(
          'No audio files processed yet',
          style: GoogleFonts.inter(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface),
        ),
        const SizedBox(height: 8),
        Text(
          'Tap Pick Audio to get started',
          style: GoogleFonts.inter(fontSize: 14, color: scheme.secondary),
        ),
      ],
    );
  }
}

class _JobCard extends StatelessWidget {
  final AudioJob job;
  final VoidCallback onDelete;
  final VoidCallback onTap;
  const _JobCard(
      {required this.job, required this.onDelete, required this.onTap});

  String _opLabel() {
    switch (job.operation) {
      case 'compress': return 'Compress';
      case 'convert':  return 'Convert';
      case 'trim':     return 'Trim';
      case 'speed':    return 'Speed';
      default:         return job.operation;
    }
  }

  String _sizeLabel() {
    final src = job.sourceSizeBytes;
    final out = job.outputSizeBytes;
    if (src == null || out == null) return '';
    final srcMb = (src / 1024 / 1024).toStringAsFixed(1);
    final outMb = (out / 1024 / 1024).toStringAsFixed(1);
    if (src > 0) {
      final saved = ((1 - out / src) * 100).round();
      return '${srcMb}MB → ${outMb}MB ($saved% saved)';
    }
    return '${outMb}MB';
  }

  String _formatDate(DateTime dt) =>
      '${dt.day}/${dt.month}/${dt.year} '
      '${dt.hour.toString().padLeft(2, '0')}:'
      '${dt.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Dismissible(
      key: Key(job.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDelete(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppColors.error,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete_rounded, color: Colors.white),
      ),
      child: Card(
        margin: const EdgeInsets.only(bottom: 10),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.audio_file_rounded,
                    size: 28,
                    color: AppColors.forgeTeal,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.forgeTealLight,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${_opLabel()} · ${job.outputFormat.toUpperCase()}',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.forgeTealDark,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        (job.outputPath ?? job.sourcePath).split('/').last,
                        style: GoogleFonts.inter(
                            fontSize: 13, fontWeight: FontWeight.w500),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (_sizeLabel().isNotEmpty)
                        Text(
                          _sizeLabel(),
                          style: GoogleFonts.inter(
                              fontSize: 11, color: scheme.secondary),
                        ),
                      Text(
                        _formatDate(job.createdAt),
                        style: GoogleFonts.inter(
                            fontSize: 12, color: scheme.secondary),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: scheme.secondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
