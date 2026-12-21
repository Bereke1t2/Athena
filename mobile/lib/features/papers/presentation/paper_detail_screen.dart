import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/prefs/user_preferences.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/athena_top_bar.dart';
import '../../../core/widgets/research_split_workspace.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/ui/ui.dart';
import '../../history/presentation/history_notifier.dart';
import 'paper_detail/paper_action_bar.dart';
import 'paper_detail/paper_detail_actions.dart';
import 'paper_detail/paper_detail_body.dart';
import 'paper_detail_notifier.dart';

class PaperDetailScreen extends ConsumerWidget {
  const PaperDetailScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(paperDetailControllerProvider(id), (prev, next) {
      if (next.hasValue &&
          next.value != null &&
          (prev == null || !prev.hasValue)) {
        if (UserPreferences.instance.authToken != null && isUuid(id)) {
          ref.read(historyNotifierProvider.notifier).recordProgress(id, 5.0);
        }
      }
    });

    final async = ref.watch(paperDetailControllerProvider(id));
    final paper = async.valueOrNull;

    return Scaffold(
      backgroundColor: context.athenaColors.canvas,
      appBar: AthenaTopBar(
        title: 'Paper',
        centerTitle: true,
        actions: [
          AthenaIconButton(
            icon: Icons.share_outlined,
            tooltip: 'Share Paper',
            iconSize: 18,
            onPressed: paper == null
                ? () => ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Paper is still loading')),
                    )
                : () => sharePaper(context, paper),
          ),
        ],
      ),
      body: ResearchSplitWorkspace(
        paperId: paper?.summary.id ?? id,
        paperTitle: paper?.title ?? 'Research Paper',
        mainPane: async.when(
          loading: () => const _DetailSkeleton(),
          error: (e, _) => ErrorView(
            failure: e,
            onRetry: () => ref.invalidate(paperDetailControllerProvider(id)),
          ),
          data: (paper) => Column(
            children: [
              Expanded(child: PaperDetailBody(paper: paper)),
              PaperActionBar(paper: paper),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(AthenaSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AthenaSkeleton(height: 28),
          SizedBox(height: AthenaSpace.sm),
          AthenaSkeleton(height: 28, width: 220),
          SizedBox(height: AthenaSpace.lg),
          AthenaSkeleton(height: 72),
          SizedBox(height: AthenaSpace.xl),
          AthenaSkeleton(height: 16),
          SizedBox(height: AthenaSpace.sm),
          AthenaSkeleton(height: 16),
          SizedBox(height: AthenaSpace.sm),
          AthenaSkeleton(height: 16, width: 160),
        ],
      ),
    );
  }
}
