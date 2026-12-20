import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/paper.dart';
import '../paper_detail_notifier.dart';
import '../widgets/citation_graph_explorer.dart';

class PaperCitationsSection extends StatelessWidget {
  const PaperCitationsSection({super.key, required this.paper});

  final PaperDetail paper;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _CitationsExplorer(
          paperId: paper.summary.id,
          citedCount: paper.summary.citedByCount,
          refCount: paper.referenceCount,
        ),
        const SizedBox(height: AthenaSpace.lg),
        CitationGraphExplorerCard(paperId: paper.summary.id),
        const SizedBox(height: AthenaSpace.lg),
        _RelatedPapers(paperId: paper.summary.id),
      ],
    );
  }
}

class _CitationsExplorer extends ConsumerStatefulWidget {
  const _CitationsExplorer(
      {required this.paperId,
      required this.citedCount,
      required this.refCount});

  final String paperId;
  final int citedCount;
  final int refCount;

  @override
  ConsumerState<_CitationsExplorer> createState() => _CitationsExplorerState();
}

class _CitationsExplorerState extends ConsumerState<_CitationsExplorer> {
  String _direction = 'in';
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    return AthenaCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.hub_rounded,
                  size: 18, color: context.athenaColors.accent),
              const SizedBox(width: AthenaSpace.sm),
              Expanded(child: Text('Citation Network', style: t.titleSm)),
              TextButton(
                onPressed: () => setState(() => _isExpanded = !_isExpanded),
                child: Text(_isExpanded ? 'Hide' : 'Explore'),
              ),
            ],
          ),
          if (_isExpanded) ...[
            const SizedBox(height: AthenaSpace.sm),
            Wrap(
              spacing: AthenaSpace.sm,
              runSpacing: AthenaSpace.sm,
              children: [
                AthenaChip(
                  label: 'Cited By (${widget.citedCount})',
                  selected: _direction == 'in',
                  onTap: () => setState(() => _direction = 'in'),
                ),
                AthenaChip(
                  label: 'References (${widget.refCount})',
                  selected: _direction == 'out',
                  onTap: () => setState(() => _direction = 'out'),
                ),
              ],
            ),
            const SizedBox(height: AthenaSpace.md),
            _PaperRows(
              async: ref.watch(paperCitationsProvider(widget.paperId,
                  direction: _direction)),
              emptyText: 'No linked papers found.',
              errorText: 'No citation records found for this view.',
              limit: 5,
            ),
          ],
        ],
      ),
    );
  }
}

class _RelatedPapers extends ConsumerWidget {
  const _RelatedPapers({required this.paperId});

  final String paperId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.athenaType;
    return AthenaCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.recommend_rounded,
                  size: 18, color: context.athenaColors.accent),
              const SizedBox(width: AthenaSpace.sm),
              Text('Related Research', style: t.titleSm),
            ],
          ),
          const SizedBox(height: AthenaSpace.md),
          _PaperRows(
            async: ref.watch(paperRelatedProvider(paperId)),
            emptyText: 'No related research discovered yet.',
            errorText: 'No related research discovered yet.',
            limit: 4,
          ),
        ],
      ),
    );
  }
}

class _PaperRows extends StatelessWidget {
  const _PaperRows({
    required this.async,
    required this.emptyText,
    required this.errorText,
    required this.limit,
  });

  final AsyncValue<List<PaperSummary>> async;
  final String emptyText;
  final String errorText;
  final int limit;

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    final c = context.athenaColors;
    return async.when(
      loading: () => const Column(
        children: [
          AthenaSkeleton(height: 16),
          SizedBox(height: AthenaSpace.md),
          AthenaSkeleton(height: 16),
        ],
      ),
      error: (_, __) => Text(errorText, style: t.caption),
      data: (papers) {
        if (papers.isEmpty) return Text(emptyText, style: t.caption);
        final shown = papers.take(limit).toList();
        return Column(
          children: [
            for (var i = 0; i < shown.length; i++) ...[
              AthenaListTile(
                title: shown[i].title,
                subtitle:
                    '${shown[i].venueName.isNotEmpty ? shown[i].venueName : "arXiv"} · ${shown[i].year > 0 ? shown[i].year : "Recent"} · ${shown[i].citedByCount} citations',
                leading: Icon(Icons.description_outlined,
                    size: 18, color: c.textMuted),
                trailing: Icon(Icons.chevron_right_rounded, color: c.textMuted),
                onTap: () => context.push('/papers/${shown[i].id}'),
              ),
              if (i < shown.length - 1)
                Divider(height: 1, color: c.borderSubtle),
            ],
          ],
        );
      },
    );
  }
}
