import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/comparison_tray_models.dart';
import '../comparison_tray_notifier.dart';

/// Docked bar showing the active multi-paper comparison tray.
/// Allows researchers to accumulate up to 4 papers across Feed, Search,
/// Topics, and Collections, and launch comparative analysis with 1 tap.
class ComparisonTrayBar extends ConsumerWidget {
  const ComparisonTrayBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tray = ref.watch(comparisonTrayProvider);
    if (tray.items.isEmpty) {
      return const SizedBox.shrink();
    }

    return AthenaDockSurface(
      child: AnimatedSize(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        alignment: Alignment.bottomCenter,
        child: tray.isExpanded ? _Expanded(tray: tray) : _Collapsed(tray: tray),
      ),
    );
  }
}

void _compare(BuildContext context, ComparisonTrayState tray) {
  context.push('/compare?ids=${tray.paperIds.join(',')}');
}

class _Collapsed extends ConsumerWidget {
  const _Collapsed({required this.tray});

  final ComparisonTrayState tray;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.athenaColors;
    final t = context.athenaType;
    final notifier = ref.read(comparisonTrayProvider.notifier);
    return InkWell(
      onTap: notifier.toggleExpanded,
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: AthenaSpace.md, vertical: AthenaSpace.sm),
        child: Row(
          children: [
            Icon(Icons.compare_arrows_rounded, size: 20, color: c.accent),
            const SizedBox(width: AthenaSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Text('Compare Papers', style: t.label),
                      const SizedBox(width: AthenaSpace.sm),
                      AthenaBadge(
                          label: '${tray.count}/4',
                          tone: AthenaBadgeTone.accent),
                    ],
                  ),
                  Text(
                    tray.canCompare
                        ? '${tray.count} papers selected for synthesis'
                        : 'Select 1 more paper to compare',
                    style: t.caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (tray.canCompare)
              AthenaButton(
                label: 'Compare',
                size: AthenaButtonSize.sm,
                onPressed: () => _compare(context, tray),
              ),
            IconButton(
              icon: const Icon(Icons.keyboard_arrow_up_rounded, size: 20),
              tooltip: 'Expand comparison tray',
              visualDensity: VisualDensity.compact,
              onPressed: notifier.toggleExpanded,
            ),
            IconButton(
              icon: const Icon(Icons.close_rounded, size: 18),
              tooltip: 'Clear comparison tray',
              visualDensity: VisualDensity.compact,
              onPressed: notifier.clear,
            ),
          ],
        ),
      ),
    );
  }
}

class _Expanded extends ConsumerWidget {
  const _Expanded({required this.tray});

  final ComparisonTrayState tray;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.athenaColors;
    final t = context.athenaType;
    final notifier = ref.read(comparisonTrayProvider.notifier);
    return Padding(
      padding: const EdgeInsets.all(AthenaSpace.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.compare_arrows_rounded, size: 18, color: c.accent),
              const SizedBox(width: AthenaSpace.sm),
              Text('COMPARISON TRAY', style: t.caption),
              const SizedBox(width: AthenaSpace.sm),
              AthenaBadge(
                  label: '${tray.count}/4', tone: AthenaBadgeTone.accent),
              const Spacer(),
              TextButton(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding:
                      const EdgeInsets.symmetric(horizontal: AthenaSpace.sm),
                ),
                onPressed: notifier.clear,
                child: const Text('Clear All'),
              ),
              IconButton(
                icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
                tooltip: 'Collapse comparison tray',
                visualDensity: VisualDensity.compact,
                onPressed: notifier.toggleExpanded,
              ),
            ],
          ),
          const SizedBox(height: AthenaSpace.sm),
          SizedBox(
            height: 80,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: tray.items.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(width: AthenaSpace.sm),
              itemBuilder: (context, index) =>
                  _TrayPaper(item: tray.items[index]),
            ),
          ),
          const SizedBox(height: AthenaSpace.md),
          Row(
            children: [
              Expanded(
                child: Text(
                  tray.canCompare
                      ? 'Ready to generate comparative matrix and synthesis.'
                      : 'Add at least 1 more paper from search or feed to compare.',
                  style: t.caption,
                ),
              ),
              const SizedBox(width: AthenaSpace.md),
              AthenaButton(
                label: 'Compare (${tray.count})',
                size: AthenaButtonSize.sm,
                onPressed:
                    tray.canCompare ? () => _compare(context, tray) : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TrayPaper extends ConsumerWidget {
  const _TrayPaper({required this.item});

  final ComparisonTrayItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.athenaColors;
    final t = context.athenaType;
    return Container(
      width: 190,
      padding: const EdgeInsets.all(AthenaSpace.sm),
      decoration: BoxDecoration(
        color: c.surfaceSunken,
        borderRadius: AthenaRadius.mdAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  item.title.isEmpty ? 'Untitled Paper' : item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: t.label,
                ),
              ),
              GestureDetector(
                onTap: () => ref
                    .read(comparisonTrayProvider.notifier)
                    .removePaper(item.paperId),
                child: Icon(Icons.close_rounded, size: 16, color: c.textMuted),
              ),
            ],
          ),
          const Spacer(),
          Text(
            [
              if (item.venue.isNotEmpty) item.venue,
              if (item.year > 0) '${item.year}',
            ].join(' · '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.caption,
          ),
        ],
      ),
    );
  }
}
