import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/search.dart';
import '../search_notifier.dart';
import 'search_idle_view.dart';

class SearchResultsView extends StatelessWidget {
  const SearchResultsView({
    super.key,
    required this.state,
    required this.onSearchWeb,
    required this.onRetry,
    required this.onLoadMore,
  });

  final SearchState state;
  final VoidCallback onSearchWeb;
  final VoidCallback onRetry;
  final VoidCallback onLoadMore;

  static AsyncValue<List<SearchResult>> _toList(
          AsyncValue<SearchPageState> page) =>
      page.when(
        data: (s) => AsyncValue<List<SearchResult>>.data(s.results),
        error: (e, st) => AsyncValue<List<SearchResult>>.error(e, st),
        loading: () => const AsyncValue<List<SearchResult>>.loading(),
      );

  @override
  Widget build(BuildContext context) {
    final page = state.page;
    final t = context.athenaType;
    final isLive = state.filters.isLive;
    final showEmptyCorpusPrompt = page.hasValue &&
        (page.valueOrNull?.results.isEmpty ?? false) &&
        !isLive;

    return Column(
      children: [
        if (page.isLoading)
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AthenaSpace.lg, vertical: AthenaSpace.md),
            child: Row(
              children: [
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: AthenaSpace.md),
                Expanded(
                  child: Text(
                    isLive
                        ? 'Querying arXiv · Semantic Scholar · OpenAlex · Crossref · Europe PMC…'
                        : 'Searching indexed research corpus…',
                    style: t.bodySm,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          )
        else if (page.hasValue)
          SearchSourceSummary(meta: page.valueOrNull!),
        if (showEmptyCorpusPrompt)
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AthenaSpace.lg, AthenaSpace.sm, AthenaSpace.lg, AthenaSpace.xs),
            child: AthenaCard(
              radius: AthenaRadius.md,
              padding: const EdgeInsets.all(AthenaSpace.md),
              child: Row(
                children: [
                  Icon(Icons.travel_explore_rounded,
                      size: 20, color: context.athenaColors.textSecondary),
                  const SizedBox(width: AthenaSpace.md),
                  Expanded(
                    child: Text(
                      'No corpus matches. Expand search to the entire live web (arXiv, OpenAlex, Crossref)?',
                      style: t.label,
                    ),
                  ),
                  const SizedBox(width: AthenaSpace.sm),
                  AthenaButton(
                    label: 'Search Web',
                    size: AthenaButtonSize.sm,
                    onPressed: onSearchWeb,
                  ),
                ],
              ),
            ),
          ),
        Expanded(
          child: page.isLoading
              ? const SingleChildScrollView(
                  physics: NeverScrollableScrollPhysics(),
                  child: AthenaSkeletonList(count: 5),
                )
              : AsyncListView<SearchResult>(
                  value: _toList(page),
                  emptyIcon: Icons.search_off,
                  emptyTitle: 'No matching research',
                  emptySubtitle: isLive
                      ? 'No papers found across research providers. Try fewer or broader terms.'
                      : 'No indexed papers found. Switch to Live Web to search across global repositories.',
                  onRetry: onRetry,
                  onLoadMore: onLoadMore,
                  isLoadingMore: page.valueOrNull?.loadingMore ?? false,
                  footerVisible: page.valueOrNull?.cursor != null,
                  itemBuilder: (context, r) => PaperCard(
                    paper: r.paper,
                    onTap: () => context.push('/papers/${r.paper.id}'),
                    badge: r.score > 0
                        ? AthenaBadge(label: r.score.toStringAsFixed(1))
                        : null,
                  ),
                ),
        ),
      ],
    );
  }
}

class SearchSourceSummary extends StatelessWidget {
  const SearchSourceSummary({super.key, required this.meta});

  final SearchPageState meta;

  static String _formatTook(int ms) =>
      ms >= 1000 ? '${(ms / 1000).toStringAsFixed(1)}s' : '${ms}ms';

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AthenaSpace.lg, AthenaSpace.xs, AthenaSpace.lg, AthenaSpace.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${meta.results.length} papers'
                '${meta.tookMs > 0 ? ' · ${_formatTook(meta.tookMs)}' : ''}',
                style: t.caption,
              ),
              if (meta.modeUsed.isNotEmpty)
                AthenaBadge(
                  label:
                      meta.modeUsed == 'live' ? 'Live web' : 'Indexed corpus',
                  tone: meta.modeUsed == 'live'
                      ? AthenaBadgeTone.openAccess
                      : AthenaBadgeTone.neutral,
                ),
            ],
          ),
          if (meta.sources.isNotEmpty) ...[
            const SizedBox(height: AthenaSpace.sm),
            Wrap(
              spacing: AthenaSpace.sm,
              runSpacing: AthenaSpace.xs,
              children: [
                for (final s in meta.sources)
                  Tooltip(
                    message: s.ok
                        ? '${searchSourceLabels[s.slug] ?? s.slug}: ${s.papers} papers returned'
                        : '${searchSourceLabels[s.slug] ?? s.slug} failed: ${s.error ?? "unavailable"}',
                    child: AthenaBadge(
                      label:
                          '${searchSourceLabels[s.slug] ?? s.slug}${s.ok ? ' (${s.papers})' : ''}',
                      icon: s.ok
                          ? Icons.check_circle_rounded
                          : Icons.error_outline_rounded,
                      tone: s.ok
                          ? AthenaBadgeTone.openAccess
                          : AthenaBadgeTone.danger,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
