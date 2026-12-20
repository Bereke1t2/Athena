import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/athena_top_bar.dart';
import '../../../core/widgets/ui/ui.dart';
import 'storage_notifier.dart';
import 'widgets/cached_pdf_list.dart';
import 'widgets/storage_actions_card.dart';
import 'widgets/storage_summary_card.dart';

/// Screen managing local device storage, offline cached PDFs, and flight packs.
class StorageScreen extends ConsumerWidget {
  const StorageScreen({super.key});

  Future<void> _confirmClear(
    BuildContext context, {
    required String title,
    required String content,
    required VoidCallback onConfirm,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          AthenaButton(
            label: 'Clear',
            size: AthenaButtonSize.sm,
            variant: AthenaButtonVariant.danger,
            onPressed: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    );
    if (confirmed == true) onConfirm();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.athenaType;
    final c = context.athenaColors;
    final state = ref.watch(storageNotifierProvider);
    final notifier = ref.read(storageNotifierProvider.notifier);

    ref.listen<StorageState>(storageNotifierProvider, (_, next) {
      if (next.message != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(next.message!),
              duration: const Duration(seconds: 2)),
        );
      }
      if (next.error != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(next.error!)));
      }
    });

    final progress = state.batchDownloadProgress;

    return AthenaScaffold(
      appBar: AthenaTopBar(
        title: 'Downloads & Storage',
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, size: 20),
            tooltip: 'Refresh Storage',
            onPressed: () => notifier.load(),
          ),
        ],
      ),
      body: state.isLoading && state.cachedPdfs.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.symmetric(
                  horizontal: AthenaSpace.lg, vertical: AthenaSpace.lg),
              children: [
                if (progress != null) ...[
                  AthenaCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.flight_takeoff_rounded,
                                color: c.textSecondary, size: 20),
                            const SizedBox(width: AthenaSpace.sm),
                            Expanded(
                                child: Text('Downloading Offline Flight Pack…',
                                    style: t.label)),
                            Text('${progress.$1} / ${progress.$2}',
                                style: t.caption),
                          ],
                        ),
                        const SizedBox(height: AthenaSpace.md),
                        LinearProgressIndicator(
                          value: progress.$2 > 0
                              ? progress.$1 / progress.$2
                              : null,
                          color: c.accent,
                          backgroundColor: c.borderSubtle,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AthenaSpace.lg),
                ],
                StorageSummaryCard(breakdown: state.breakdown),
                const SizedBox(height: AthenaSpace.xl),
                const SectionHeader(title: 'Storage actions'),
                StorageActionsCard(
                  breakdown: state.breakdown,
                  notifier: notifier,
                  onConfirm: (
                          {required title,
                          required content,
                          required onConfirm}) =>
                      _confirmClear(context,
                          title: title, content: content, onConfirm: onConfirm),
                ),
                const SizedBox(height: AthenaSpace.xl),
                Row(
                  children: [
                    Text('Offline papers', style: t.titleSm),
                    const SizedBox(width: AthenaSpace.sm),
                    AthenaBadge(label: '${state.cachedPdfs.length}'),
                  ],
                ),
                const SizedBox(height: AthenaSpace.md),
                CachedPdfList(
                    files: state.cachedPdfs, onDelete: notifier.deletePdf),
              ],
            ),
    );
  }
}
