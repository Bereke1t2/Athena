import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/papers/domain/paper.dart';
import '../theme/app_theme.dart';
import 'state_views.dart';
import 'ui/ui.dart';

/// Card tile for a paper summary; used by feed/search/topic lists.
class PaperCard extends StatelessWidget {
  const PaperCard({
    super.key,
    required this.paper,
    this.onTap,
    this.badge,
    this.compact = false,
  });

  const PaperCard.compact({super.key, required this.paper, this.onTap, this.badge})
      : compact = true;

  final PaperSummary paper;
  final VoidCallback? onTap;
  final bool compact;

  /// Optional trailing footer widget (e.g. relevance score in search results).
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    final colors = context.athenaColors;
    final abstractText = paper.abstract;
    final venue = paper.venueName.isEmpty
        ? paper.publicationType.replaceAll('_', ' ')
        : paper.venueName;
    final meta = [if (venue.isNotEmpty) venue, if (paper.year > 0) '${paper.year}'].join(' · ');
    final hasBadges = paper.isSeminal || paper.isOpenAccess || paper.hasCode;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 0 : AthenaSpace.lg,
        vertical: AthenaSpace.xs + 2,
      ),
      child: AthenaCard(
        onTap: onTap,
        padding: EdgeInsets.all(compact ? AthenaSpace.md : AthenaSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(meta, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.caption),
            const SizedBox(height: AthenaSpace.sm),
            Text(
              paper.title,
              maxLines: compact ? 2 : 3,
              overflow: TextOverflow.ellipsis,
              style: t.titleSm,
            ),
            if (!compact && abstractText != null && abstractText.isNotEmpty) ...[
              const SizedBox(height: AthenaSpace.sm),
              Text(
                abstractText,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: t.bodySm,
              ),
            ],
            if (hasBadges) ...[
              const SizedBox(height: AthenaSpace.md),
              Wrap(
                spacing: AthenaSpace.sm,
                runSpacing: AthenaSpace.xs,
                children: [
                  if (paper.isSeminal)
                    const AthenaBadge(
                      key: Key('seminal-paper-badge'),
                      label: 'Seminal',
                      tone: AthenaBadgeTone.seminal,
                      icon: Icons.auto_awesome,
                    ),
                  if (paper.isOpenAccess)
                    const AthenaBadge(label: 'OA', tone: AthenaBadgeTone.openAccess),
                  if (paper.hasCode)
                    const AthenaBadge(
                      key: Key('code-available-badge'),
                      label: 'Code',
                      tone: AthenaBadgeTone.code,
                      icon: Icons.code_rounded,
                    ),
                ],
              ),
            ],
            const SizedBox(height: AthenaSpace.md),
            Row(
              children: [
                Icon(Icons.format_quote_rounded, size: 16, color: colors.textMuted),
                const SizedBox(width: AthenaSpace.xs),
                Text(_count(paper.citedByCount), style: t.caption),
                const Spacer(),
                if (badge != null)
                  badge!
                else
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Read', style: t.label.copyWith(color: colors.accent)),
                      const SizedBox(width: AthenaSpace.xs),
                      Icon(Icons.arrow_forward_rounded, size: 16, color: colors.accent),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static String _count(int n) => n >= 1000
      ? '${(n / 1000).toStringAsFixed(n >= 10000 ? 0 : 1)}k'
      : '$n';
}

/// Generic list view over an [AsyncValue] of a list, rendering the four
/// canonical states (loading/error/empty/content) plus an optional
/// load-more footer driven by scroll position.
class AsyncListView<T> extends StatefulWidget {
  const AsyncListView({
    super.key,
    required this.value,
    required this.itemBuilder,
    required this.emptyIcon,
    required this.emptyTitle,
    this.emptySubtitle,
    this.onRetry,
    this.onLoadMore,
    this.isLoadingMore = false,
    this.onRefresh,
    this.footerVisible = true,
  });

  final AsyncValue<List<T>> value;
  final Widget Function(BuildContext, T item) itemBuilder;
  final IconData emptyIcon;
  final String emptyTitle;
  final String? emptySubtitle;
  final VoidCallback? onRetry;

  /// Called once when the list end scrolls into view.
  final VoidCallback? onLoadMore;
  final bool isLoadingMore;
  final Future<void> Function()? onRefresh;

  /// Show the load-more footer slot at all (false when no next cursor).
  final bool footerVisible;

  @override
  State<AsyncListView<T>> createState() => _AsyncListViewState<T>();
}

class _AsyncListViewState<T> extends State<AsyncListView<T>> {
  var _loadMoreRequested = false;

  @override
  Widget build(BuildContext context) {
    return widget.value.when(
      loading: () => ListView.builder(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: 6,
        itemBuilder: (context, i) => const _SkeletonCard(),
      ),
      error: (e, _) => ErrorView(failure: e, onRetry: widget.onRetry),
      data: (items) {
        if (items.isEmpty) {
          return EmptyView(
            icon: widget.emptyIcon,
            title: widget.emptyTitle,
            subtitle: widget.emptySubtitle,
          );
        }
        final showFooter = widget.footerVisible && widget.onLoadMore != null;
        final body = ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: items.length + (showFooter ? 1 : 0),
          itemBuilder: (context, i) {
            if (i == items.length) {
              if (!_loadMoreRequested && !widget.isLoadingMore) {
                _loadMoreRequested = true;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted) return;
                  _loadMoreRequested = false;
                  widget.onLoadMore?.call();
                });
              }
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: widget.isLoadingMore
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const SizedBox.shrink(),
                ),
              );
            }
            return widget.itemBuilder(context, items[i]);
          },
        );
        if (widget.onRefresh == null) return body;
        return RefreshIndicator(onRefresh: widget.onRefresh!, child: body);
      },
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard();

  @override
  Widget build(BuildContext context) {
    final shade = context.athenaColors.surfaceSunken;
    Widget bar(double w, double h) => Container(
          width: w,
          height: h,
          decoration: BoxDecoration(color: shade, borderRadius: BorderRadius.circular(6)),
        );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            bar(double.infinity, 16),
            const SizedBox(height: 8),
            FractionallySizedBox(
              widthFactor: 0.6,
              alignment: Alignment.centerLeft,
              child: bar(double.infinity, 16),
            ),
            const SizedBox(height: 12),
            FractionallySizedBox(
              widthFactor: 0.4,
              alignment: Alignment.centerLeft,
              child: bar(double.infinity, 11),
            ),
          ],
        ),
      ),
    );
  }
}

/// Horizontal Featured Hero Card matching the reference image layout.
class FeaturedPaperCard extends StatelessWidget {
  const FeaturedPaperCard({super.key, required this.paper, this.onTap});

  final PaperSummary paper;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Cover Thumbnail Graphic
              Container(
                width: 90,
                height: 110,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: LinearGradient(
                    colors: [context.athenaColors.audioIndigo, context.athenaColors.aiViolet],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      right: -10,
                      bottom: -10,
                      child: Icon(
                        Icons.auto_stories_rounded,
                        size: 56,
                        color: Colors.white.withValues(alpha: 0.25),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              '${paper.year}',
                              style: context.athenaType.caption.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            paper.publicationType.replaceAll('_', ' ').toUpperCase(),
                            style: context.athenaType.caption.copyWith(color: Colors.white.withValues(alpha: 0.9), fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Paper Content & Author Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Author Row (matching reference image author pill)
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 11,
                          backgroundColor: theme.colorScheme.primaryContainer,
                          child: Icon(
                            Icons.person_rounded,
                            size: 13,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            paper.venueName.isNotEmpty ? paper.venueName : 'Researcher',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.athenaType.caption.copyWith(color: context.athenaColors.textPrimary, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    // Title
                    Text(
                      paper.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.athenaType.body.copyWith(fontWeight: FontWeight.w600, height: 1.25),
                    ),
                    if (paper.abstract != null && paper.abstract!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        paper.abstract!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.athenaType.caption,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Vertical Cover Card matching the bottom carousel in the reference image.
class TopPaperCoverCard extends StatelessWidget {
  const TopPaperCoverCard({super.key, required this.paper, this.onTap});

  final PaperSummary paper;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: 110,
      margin: const EdgeInsets.only(right: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cover Art Container (3:4 ratio)
            Container(
              height: 130,
              width: 110,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: LinearGradient(
                  colors: [context.athenaColors.codeViolet, context.athenaColors.audioIndigo],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
              ),
              child: Stack(
                children: [
                  Positioned(
                    top: -10,
                    left: -10,
                    child: CircleAvatar(
                      radius: 26,
                      backgroundColor: Colors.white.withValues(alpha: 0.15),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (paper.isOpenAccess)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                            decoration: BoxDecoration(
                              color: AthenaPalette.amber,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'OA',
                              style: context.athenaType.caption.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
                            ),
                          ),
                        const Spacer(),
                        Text(
                          paper.title,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: context.athenaType.caption.copyWith(color: Colors.white, fontWeight: FontWeight.w800, height: 1.2),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              paper.venueName.isNotEmpty ? paper.venueName : '${paper.year}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
