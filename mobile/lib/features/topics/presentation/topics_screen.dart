import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/athena_top_bar.dart';
import '../../../core/widgets/paper_card.dart';
import '../../../core/widgets/ui/ui.dart';
import '../../follows/presentation/follows_notifier.dart';
import '../domain/topic.dart';
import 'topics_notifier.dart';
import 'widgets/topic_tile.dart';

AsyncValue<List<Topic>> _list(AsyncValue<TopicListState> page) => page.when(
      data: (s) => AsyncValue<List<Topic>>.data(s.items),
      error: (e, st) => AsyncValue<List<Topic>>.error(e, st),
      loading: () => const AsyncValue<List<Topic>>.loading(),
    );

class TopicsScreen extends ConsumerStatefulWidget {
  const TopicsScreen({super.key, this.initialFilter});

  final String? initialFilter;

  @override
  ConsumerState<TopicsScreen> createState() => _TopicsScreenState();
}

class _TopicsScreenState extends ConsumerState<TopicsScreen> {
  final _searchController = TextEditingController();
  late String _selectedSegment;

  @override
  void initState() {
    super.initState();
    _selectedSegment = widget.initialFilter ?? '';
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(topicListNotifierProvider);
    final notifier = ref.read(topicListNotifierProvider.notifier);
    final followsState = ref.watch(followsNotifierProvider);

    // If 'following' segment is selected, curate from followed topics
    AsyncValue<List<Topic>> listValue;
    if (_selectedSegment == 'following') {
      final query = _searchController.text.trim().toLowerCase();
      final corpusItems = async.valueOrNull?.items ?? const <Topic>[];
      final corpusMap = {for (final t in corpusItems) t.slug.toLowerCase(): t};

      final items = followsState.followedTopics.map((f) {
        final existing = corpusMap[f.topicSlug.toLowerCase()];
        if (existing != null) return existing;
        return Topic(
          slug: f.topicSlug,
          name: f.topicName,
          kind: 'topic',
          paperCountEstimate: 0,
        );
      }).where((t) {
        if (query.isEmpty) return true;
        return t.name.toLowerCase().contains(query) ||
            t.slug.toLowerCase().contains(query);
      }).toList();

      listValue = AsyncValue.data(items);
    } else {
      listValue = _list(async);
    }

    final following = _selectedSegment == 'following';

    return AthenaScaffold(
      appBar: const AthenaTopBar(title: 'Topics', showLeading: false),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AthenaSpace.lg, AthenaSpace.xs, AthenaSpace.lg, AthenaSpace.sm),
            child: SearchBar(
              controller: _searchController,
              hintText: 'Search topics, fields, and disciplines…',
              leading: const Icon(Icons.search_rounded),
              trailing: [
                if (_searchController.text.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () {
                      _searchController.clear();
                      setState(() {});
                      if (!following) notifier.search('');
                    },
                  ),
              ],
              onChanged: (val) {
                setState(() {});
                if (!following) notifier.search(val);
              },
              elevation: const WidgetStatePropertyAll(0),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AthenaSpace.lg, vertical: AthenaSpace.xs),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: '', label: Text('All')),
                ButtonSegment(value: 'following', label: Text('Following')),
                ButtonSegment(value: 'field', label: Text('Fields')),
                ButtonSegment(value: 'topic', label: Text('Topics')),
              ],
              selected: {_selectedSegment},
              showSelectedIcon: false,
              onSelectionChanged: (s) {
                final chosen = s.first;
                setState(() => _selectedSegment = chosen);
                if (chosen != 'following') notifier.setKind(chosen);
              },
            ),
          ),
          const SizedBox(height: AthenaSpace.sm),
          Expanded(
            child: AsyncListView<Topic>(
              value: listValue,
              onRetry: following ? () async {} : notifier.refresh,
              onLoadMore: following ? () async {} : notifier.loadMore,
              isLoadingMore:
                  following ? false : (async.valueOrNull?.loadingMore ?? false),
              footerVisible:
                  following ? false : (async.valueOrNull?.cursor != null),
              emptyIcon: following
                  ? Icons.bookmark_border_rounded
                  : Icons.category_outlined,
              emptyTitle: following ? 'No followed topics' : 'No topics found',
              emptySubtitle: following
                  ? 'You haven\'t subscribed to any topics yet. Switch to All or Fields to follow areas of interest.'
                  : 'Try adjusting your search terms or filter selection.',
              itemBuilder: (context, t) => TopicTile(
                topic: t,
                isFollowed: followsState.isTopicFollowed(t.slug),
                onToggleFollow: () => ref
                    .read(followsNotifierProvider.notifier)
                    .toggleTopicFollow(t.slug, t.name),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
