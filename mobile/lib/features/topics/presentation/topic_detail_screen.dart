import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/athena_top_bar.dart';
import '../../../core/widgets/paper_card.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/ui/ui.dart';
import '../../auth/presentation/auth_notifier.dart';
import '../../follows/presentation/follows_notifier.dart';
import '../domain/topic.dart';
import 'topics_notifier.dart';
import 'widgets/topic_taxonomy_graph.dart';

class TopicDetailScreen extends ConsumerStatefulWidget {
  const TopicDetailScreen({super.key, required this.slug});

  final String slug;

  @override
  ConsumerState<TopicDetailScreen> createState() => _TopicDetailScreenState();
}

class _TopicDetailScreenState extends ConsumerState<TopicDetailScreen> {
  String _sort = 'newest';

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    final topicAsync = ref.watch(topicDetailControllerProvider(widget.slug));
    final papersAsync =
        ref.watch(topicPapersNotifierProvider(widget.slug, sort: _sort));

    return AthenaScaffold(
      appBar: AthenaTopBar(title: topicAsync.valueOrNull?.name ?? 'Topic'),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(topicDetailControllerProvider(widget.slug));
          ref.invalidate(topicPapersNotifierProvider(widget.slug, sort: _sort));
        },
        child: NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            if (notification.metrics.pixels >=
                notification.metrics.maxScrollExtent - 350) {
              final page = papersAsync.valueOrNull;
              if (page?.nextCursor != null) {
                ref
                    .read(topicPapersNotifierProvider(widget.slug, sort: _sort)
                        .notifier)
                    .loadMore();
              }
            }
            return false;
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              topicAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(AthenaSpace.xxxl),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) => ErrorView(
                  failure: e,
                  onRetry: () => ref
                      .invalidate(topicDetailControllerProvider(widget.slug)),
                ),
                data: (topic) => _TopicHeader(topic: topic),
              ),
              const SizedBox(height: AthenaSpace.xl),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AthenaSpace.lg),
                child: Row(
                  children: [
                    Text('Papers', style: t.titleSm),
                    const Spacer(),
                    AthenaChip(
                      label: 'Newest',
                      selected: _sort == 'newest',
                      onTap: () => setState(() => _sort = 'newest'),
                    ),
                    const SizedBox(width: AthenaSpace.sm),
                    AthenaChip(
                      label: 'Most Cited',
                      selected: _sort == 'citations',
                      onTap: () => setState(() => _sort = 'citations'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AthenaSpace.sm),
              papersAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(AthenaSpace.xxxl),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) => ErrorView(
                  failure: e,
                  onRetry: () => ref.invalidate(
                      topicPapersNotifierProvider(widget.slug, sort: _sort)),
                ),
                data: (page) {
                  if (page.items.isEmpty) {
                    return const EmptyView(
                      icon: Icons.article_outlined,
                      title: 'No papers under this topic yet',
                    );
                  }
                  return Column(
                    children: [
                      for (final p in page.items)
                        PaperCard(
                            paper: p,
                            onTap: () => context.push('/papers/${p.id}')),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            vertical: AthenaSpace.xl),
                        child: Center(
                          child: page.nextCursor != null
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2.2),
                                )
                              : Text('End of papers for this topic',
                                  style: t.caption),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopicHeader extends ConsumerWidget {
  const _TopicHeader({required this.topic});

  final Topic topic;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.athenaType;
    final isFollowed =
        ref.watch(followsNotifierProvider).isTopicFollowed(topic.slug);

    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AthenaSpace.lg, vertical: AthenaSpace.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: AthenaSpace.sm,
                  runSpacing: AthenaSpace.xs,
                  children: [
                    AthenaBadge(label: topic.isField ? 'Field' : 'Topic'),
                    AthenaBadge(label: '${topic.paperCountEstimate} papers'),
                    if (topic.parentName != null)
                      AthenaBadge(label: 'in ${topic.parentName!}'),
                  ],
                ),
              ),
              const SizedBox(width: AthenaSpace.sm),
              AthenaButton(
                label: isFollowed ? 'Following' : 'Follow Topic',
                icon: isFollowed ? Icons.check_rounded : Icons.add_rounded,
                size: AthenaButtonSize.sm,
                variant: isFollowed
                    ? AthenaButtonVariant.secondary
                    : AthenaButtonVariant.primary,
                onPressed: () {
                  final isAuthenticated =
                      ref.read(authNotifierProvider).isAuthenticated;
                  ref
                      .read(followsNotifierProvider.notifier)
                      .toggleTopicFollow(topic.slug, topic.name);
                  if (!isAuthenticated && !isFollowed) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                            'Topic followed! Sign in anytime to sync across devices.'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  }
                },
              ),
            ],
          ),
          if (topic.description.isNotEmpty) ...[
            const SizedBox(height: AthenaSpace.md),
            Text(topic.description, style: t.body),
          ],
          TopicTaxonomyGraphCard(topic: topic),
          if (topic.children.isNotEmpty) ...[
            const SizedBox(height: AthenaSpace.lg),
            Text('Subtopics', style: t.titleSm),
            const SizedBox(height: AthenaSpace.sm),
            Wrap(
              spacing: AthenaSpace.sm,
              runSpacing: AthenaSpace.sm,
              children: [
                for (final c in topic.children)
                  AthenaChip(
                    label: Topic.displayNameForSlug(c),
                    onTap: () => context.push('/topics/$c'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
