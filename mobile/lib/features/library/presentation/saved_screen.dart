import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/prefs/saved_papers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/athena_top_bar.dart';
import '../../../core/widgets/ui/ui.dart';
import '../../annotations/presentation/widgets/highlights_tab_view.dart';
import '../../collections/presentation/widgets/collections_tab_view.dart';
import 'widgets/history_tab.dart';
import 'widgets/saved_papers_tab.dart';

/// The research library: saved papers and reading progress history.
class SavedScreen extends ConsumerWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.athenaColors;
    final t = context.athenaType;
    final saved = ref.watch(savedPapersProvider);

    return DefaultTabController(
      length: 4,
      child: AthenaScaffold(
        appBar: AthenaTopBar(
          title: 'Library',
          showLeading: false,
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            indicatorColor: c.accent,
            dividerColor: c.borderSubtle,
            labelColor: c.textPrimary,
            unselectedLabelColor: c.textMuted,
            labelStyle: t.label,
            unselectedLabelStyle: t.label,
            tabs: [
              Tab(text: 'Saved (${saved.length})'),
              const Tab(text: 'Collections'),
              const Tab(text: 'History'),
              const Tab(text: 'Highlights'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            SavedPapersTab(),
            CollectionsTabView(),
            HistoryTab(),
            HighlightsTabView(),
          ],
        ),
      ),
    );
  }
}
