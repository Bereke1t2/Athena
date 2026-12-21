import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../history/presentation/history_notifier.dart';

class HistoryTab extends ConsumerWidget {
  const HistoryTab({super.key});

  Future<void> _confirmClear(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear reading history?'),
        content: const Text(
            'This will remove all reading progress history across devices.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child:
                Text('Clear', style: TextStyle(color: ctx.athenaColors.danger)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ref.read(historyNotifierProvider.notifier).clearHistory();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(historyNotifierProvider);
    final t = context.athenaType;
    final c = context.athenaColors;

    if (state.isLoading && state.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.items.isEmpty) {
      return const EmptyView(
        icon: Icons.history_rounded,
        title: 'No reading history yet',
        subtitle:
            'Papers you read in the article reader or PDF viewer will appear here with your progress.',
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
              AthenaSpace.lg, AthenaSpace.md, AthenaSpace.sm, 0),
          child: Row(
            children: [
              Expanded(child: Text('Recently read', style: t.titleSm)),
              TextButton.icon(
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: const Text('Clear'),
                onPressed: () => _confirmClear(context, ref),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(
                horizontal: AthenaSpace.lg, vertical: AthenaSpace.sm),
            itemCount: state.items.length,
            separatorBuilder: (_, __) => const SizedBox(height: AthenaSpace.sm),
            itemBuilder: (context, i) {
              final entry = state.items[i];
              final paper = entry.paper;
              final pct = entry.progressPercent.clamp(0.0, 100.0);
              final done = entry.completed || pct >= 95;
              return AthenaCard(
                onTap: () => context.push('/papers/${paper.id}'),
                padding: const EdgeInsets.all(AthenaSpace.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      paper.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.body.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: AthenaSpace.sm),
                    ClipRRect(
                      borderRadius: AthenaRadius.pillAll,
                      child: LinearProgressIndicator(
                        value: pct / 100.0,
                        minHeight: 4,
                        backgroundColor: c.borderSubtle,
                        color: done ? c.openAccessEmerald : c.accent,
                      ),
                    ),
                    const SizedBox(height: AthenaSpace.sm),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${pct.round()}% read · ${done ? "Completed" : "In progress"}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.caption,
                          ),
                        ),
                        Text(
                          '${entry.lastReadAt.day}/${entry.lastReadAt.month}/${entry.lastReadAt.year}',
                          style: t.caption,
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
