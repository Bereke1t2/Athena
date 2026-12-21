import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/research_split_workspace.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/paper.dart';
import 'paper_abstract_section.dart';
import 'paper_ai_section.dart';
import 'paper_authors_section.dart';
import 'paper_citations_section.dart';
import 'paper_code_data_card.dart';
import 'paper_detail_actions.dart';
import 'paper_header.dart';
import 'paper_identifiers_section.dart';
import 'paper_metrics.dart';
import 'paper_notes_section.dart';
import 'paper_topics_section.dart';

const _gap = SizedBox(height: AthenaSpace.xl);

class PaperDetailBody extends StatefulWidget {
  const PaperDetailBody({super.key, required this.paper});

  final PaperDetail paper;

  @override
  State<PaperDetailBody> createState() => _PaperDetailBodyState();
}

class _PaperDetailBodyState extends State<PaperDetailBody>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this)..addListener(_onTab);
  }

  @override
  void dispose() {
    _tabs
      ..removeListener(_onTab)
      ..dispose();
    super.dispose();
  }

  void _onTab() {
    if (mounted) setState(() {});
  }

  PaperDetail get _paper => widget.paper;

  Widget _viewCodeButton(BuildContext context) {
    final url = paperCodeUrl(_paper);
    if (url == null) return const SizedBox.shrink();
    final label = _paper.codeRepositories.isNotEmpty
        ? 'View Repository (${_paper.codeRepositories.first.displayName})'
        : 'View Code Repository';
    return Align(
      alignment: Alignment.centerLeft,
      child: AthenaButton(
        key: const Key('quick-view-code-button'),
        label: label,
        icon: Icons.code_rounded,
        variant: AthenaButtonVariant.secondary,
        size: AthenaButtonSize.sm,
        onPressed: () => openPaperLink(context, url),
      ),
    );
  }

  List<Widget> _overview(BuildContext context) => [
        PaperAbstractSection(paper: _paper),
        if ((_paper.summary.abstract ?? '').isNotEmpty) _gap,
        PaperAuthorsSection(paper: _paper),
        if (_paper.authors.isNotEmpty) _gap,
        PaperTopicsSection(paper: _paper),
        if (_paper.topics.isNotEmpty) _gap,
        if (paperCodeUrl(_paper) != null) ...[_viewCodeButton(context), _gap],
        PaperNotesSection(paper: _paper),
        _gap,
        PaperIdentifiersSection(paper: _paper),
      ];

  Widget _codeCard(BuildContext context) => PaperCodeDataCard(
        paper: _paper,
        onOpenUrl: (url) => openPaperLink(context, url),
      );

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= kDesktopSplitBreakpoint;
    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PaperHeader(paper: _paper),
        const SizedBox(height: AthenaSpace.lg),
        PaperMetrics(paper: _paper),
      ],
    );
    const pad = EdgeInsets.fromLTRB(
        AthenaSpace.lg, AthenaSpace.md, AthenaSpace.lg, AthenaSpace.xl);

    if (wide) {
      return SingleChildScrollView(
        padding: pad,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            header,
            _gap,
            ..._overview(context),
            _gap,
            PaperAiSection(paper: _paper),
            _gap,
            _codeCard(context),
            _gap,
            PaperCitationsSection(paper: _paper),
          ],
        ),
      );
    }

    final Widget content = switch (_tabs.index) {
      0 => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: _overview(context)),
      1 => PaperAiSection(paper: _paper),
      2 => _codeCard(context),
      _ => PaperCitationsSection(paper: _paper),
    };

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: pad,
          sliver: SliverToBoxAdapter(child: header),
        ),
        SliverPersistentHeader(
          pinned: true,
          delegate: _TabBarDelegate(
            TabBar(
              controller: _tabs,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: const [
                Tab(text: 'Overview'),
                Tab(text: 'AI'),
                Tab(text: 'Code & Data'),
                Tab(text: 'Citations'),
              ],
            ),
            context.athenaColors.canvas,
          ),
        ),
        SliverPadding(
          padding: pad,
          sliver: SliverToBoxAdapter(child: content),
        ),
      ],
    );
  }
}

class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  _TabBarDelegate(this.tabBar, this.color);

  final TabBar tabBar;
  final Color color;

  @override
  double get minExtent => tabBar.preferredSize.height;
  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(
          BuildContext context, double shrinkOffset, bool overlapsContent) =>
      ColoredBox(color: color, child: tabBar);

  @override
  bool shouldRebuild(_TabBarDelegate old) =>
      old.tabBar != tabBar || old.color != color;
}
