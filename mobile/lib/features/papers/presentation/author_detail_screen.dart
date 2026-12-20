import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/athena_top_bar.dart';
import '../../../core/widgets/paper_card.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/ui/ui.dart';
import '../../follows/presentation/follows_notifier.dart';
import 'author_detail/author_profile_card.dart';
import 'author_detail_notifier.dart';

/// Screen presenting an author's scholarly profile, impact metrics, and catalog of publications.
class AuthorDetailScreen extends ConsumerWidget {
  const AuthorDetailScreen({super.key, required this.id, this.initialName});

  final String id;
  final String? initialName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.athenaType;
    final state = ref.watch(authorDetailProvider(id));
    final notifier = ref.read(authorDetailProvider(id).notifier);
    final follows = ref.watch(followsNotifierProvider);

    final displayName = state.author?.displayName.isNotEmpty == true
        ? state.author!.displayName
        : (initialName ?? 'Author Profile');

    return AthenaScaffold(
      appBar: AthenaTopBar(title: displayName),
      body: RefreshIndicator(
        onRefresh: notifier.refresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AthenaSpace.lg,
                    AthenaSpace.lg, AthenaSpace.lg, AthenaSpace.md),
                child: AuthorProfileCard(
                  displayName: displayName,
                  author: state.author,
                  totalWorks: state.totalWorks,
                  isFollowing: follows.isAuthorFollowed(id),
                  onToggleFollow: () => ref
                      .read(followsNotifierProvider.notifier)
                      .toggleAuthorFollow(id, displayName),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AthenaSpace.lg,
                    AthenaSpace.sm, AthenaSpace.lg, AthenaSpace.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'WORKS CATALOG (${state.totalWorks > 0 ? state.totalWorks : state.works.length})',
                      style: t.label,
                    ),
                    const SizedBox(height: AthenaSpace.sm),
                    Wrap(
                      spacing: AthenaSpace.sm,
                      children: [
                        AthenaChip(
                          label: 'Citations',
                          selected: state.sort == 'citations',
                          onTap: () => notifier.setSort('citations'),
                        ),
                        AthenaChip(
                          label: 'Newest',
                          selected: state.sort == 'recent',
                          onTap: () => notifier.setSort('recent'),
                        ),
                        AthenaChip(
                          label: 'Title',
                          selected: state.sort == 'title',
                          onTap: () => notifier.setSort('title'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (state.isLoading && state.works.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (state.works.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyView(
                  icon: Icons.auto_stories_outlined,
                  title: 'No cataloged publications yet',
                  subtitle:
                      "Papers linked to this author in Athena's research graph will appear here.",
                ),
              )
            else
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final paper = state.works[index];
                    return PaperCard(
                        paper: paper,
                        onTap: () => context.push('/papers/${paper.id}'));
                  },
                  childCount: state.works.length,
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: AthenaSpace.xxl)),
          ],
        ),
      ),
    );
  }
}
