import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/dot_grid_background.dart';
import '../../../core/widgets/paper_card.dart';
import '../../../core/widgets/ui/ui.dart';
import '../../auth/presentation/auth_notifier.dart';
import '../../history/domain/reading_history.dart';
import '../../history/presentation/history_notifier.dart';
import '../../papers/domain/audio_playback.dart';
import '../../papers/presentation/audio_player_notifier.dart';
import '../../papers/presentation/paper_audio_player_screen.dart';
import '../domain/feed.dart';
import 'feed_notifier.dart';
import 'widgets/feed_continue_section.dart';
import 'widgets/feed_greeting.dart';
import 'widgets/feed_header.dart';
import 'widgets/feed_paper_badge.dart';
import 'widgets/feed_topic_chips.dart';

class FeedScreen extends ConsumerStatefulWidget {
  const FeedScreen({super.key});

  @override
  ConsumerState<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends ConsumerState<FeedScreen> {
  FeedSection _section = FeedSection.latest;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 350) {
      ref.read(feedNotifierProvider(_section).notifier).loadMore();
    }
  }

  void _scrollToTop() {
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
  }

  void _openPlayer(AudioTrack track) {
    ref.read(audioPlayerProvider.notifier).playTrack(track);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => const PaperAudioPlayerScreen(),
      ),
    );
  }

  HistoryEntry? _readingInProgress() {
    if (ref.watch(authNotifierProvider).user == null) return null;
    final items = ref.watch(historyNotifierProvider).items;
    for (final e in items) {
      if (!e.completed && e.progressPercent > 0) return e;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final userName = authState.user?.displayName.isNotEmpty == true
        ? authState.user!.displayName.split(' ').first
        : 'Scholar';
    final async = ref.watch(feedNotifierProvider(_section));
    final items = async.valueOrNull?.items ?? [];
    final audioState = ref.watch(audioPlayerProvider);
    final activeTopic = ref.watch(activeTopicFilterProvider);
    final reading = _readingInProgress();
    final recent = audioState.recentTracks.take(2).toList();
    final t = context.athenaType;

    return Scaffold(
      backgroundColor: context.athenaColors.canvas,
      body: SafeArea(
        child: DotGridBackground(
          child: RefreshIndicator(
            onRefresh: () =>
                ref.read(feedNotifierProvider(_section).notifier).refresh(),
            child: CustomScrollView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                    child: FeedHeader(firstPaper: items.firstOrNull?.paper)),
                SliverToBoxAdapter(child: FeedGreeting(userName: userName)),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(top: AthenaSpace.sm),
                    child: FeedTopicChips(
                      activeTopic: activeTopic,
                      onSelected: (slug) {
                        ref.read(activeTopicFilterProvider.notifier).state =
                            slug;
                        _scrollToTop();
                      },
                    ),
                  ),
                ),
                if (recent.isNotEmpty || reading != null)
                  SliverToBoxAdapter(
                    child: FeedContinueSection(
                      tracks: recent,
                      playingTrackId: audioState.isPlaying
                          ? audioState.currentTrack?.id
                          : null,
                      reading: reading,
                      onPlay: _openPlayer,
                      onOpenTrack: (track) => track.paperId != null
                          ? context.push('/papers/${track.paperId}')
                          : _openPlayer(track),
                      onOpenPaper: (id) => context.push('/papers/$id'),
                      onSeeAll: () => context.go('/saved'),
                    ),
                  ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AthenaSpace.xl,
                      AthenaSpace.xl,
                      AthenaSpace.xl,
                      AthenaSpace.md,
                    ),
                    child: AthenaSegmented<FeedSection>(
                      options: const {
                        FeedSection.latest: 'Latest',
                        FeedSection.trending: 'Trending',
                        FeedSection.recommended: 'For you',
                      },
                      value: _section,
                      onChanged: (s) {
                        setState(() => _section = s);
                        _scrollToTop();
                      },
                    ),
                  ),
                ),
                if (items.isEmpty)
                  const SliverToBoxAdapter(child: AthenaSkeletonList())
                else
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, i) {
                        final item = items[i];
                        return PaperCard(
                          paper: item.paper,
                          badge: feedPaperBadge(
                              section: _section, item: item, rank: i),
                          onTap: () => context.push('/papers/${item.paper.id}'),
                        );
                      },
                      childCount: items.length,
                    ),
                  ),
                if (async.valueOrNull?.loadingMore == true)
                  const SliverToBoxAdapter(child: AthenaSkeletonList(count: 1))
                else if (async.valueOrNull != null &&
                    async.valueOrNull!.cursor == null &&
                    items.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding:
                          const EdgeInsets.symmetric(vertical: AthenaSpace.xl),
                      child: Center(
                        child: Text("You've reached the end of today's papers",
                            style: t.caption),
                      ),
                    ),
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 150)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
