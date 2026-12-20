import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/di.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ai_formatted_text.dart';
import '../../../core/widgets/floating_research_prompt_bar.dart';
import '../../../core/widgets/research_split_workspace.dart';
import '../../../core/widgets/ui/ui.dart';
import '../../annotations/presentation/annotations_notifier.dart';
import '../../annotations/presentation/widgets/annotations_sheet.dart';
import '../../history/presentation/history_notifier.dart';
import '../domain/article_content.dart';

final articleContentProvider =
    FutureProvider.family<ArticleContent, String>((ref, id) async {
  final repo = ref.watch(paperRepositoryProvider);
  return repo.getArticleContent(id);
});

class ArticleReaderScreen extends ConsumerStatefulWidget {
  const ArticleReaderScreen({
    super.key,
    required this.paperId,
    this.title,
  });

  final String paperId;
  final String? title;

  @override
  ConsumerState<ArticleReaderScreen> createState() =>
      _ArticleReaderScreenState();
}

class _ArticleReaderScreenState extends ConsumerState<ArticleReaderScreen> {
  final ScrollController _scrollController = ScrollController();
  final Map<int, GlobalKey> _sectionKeys = {};
  double _fontScale = 1.0;
  ReaderThemeMode? _readerMode;
  double _lastReportedProgress = 0.0;
  final Set<int> _collapsedSections = {};

  static String _formattedDate() {
    final now = DateTime.now();
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    return '${months[now.month - 1]} ${now.day}, ${now.year}';
  }

  void _showMoreActions(BuildContext context, ArticleContent? article) {
    final c = context.athenaColors;
    showAthenaSheet<void>(
      context: context,
      title: 'Reader options',
      builder: (ctx) => Column(
        children: [
          AthenaListTile(
            leading: Icon(Icons.format_size_rounded, color: c.textSecondary),
            title: 'Text Size & Reading Theme',
            onTap: () {
              Navigator.pop(ctx);
              _showReadingSettings(context);
            },
          ),
          if (article != null && article.sections.isNotEmpty)
            AthenaListTile(
              leading: Icon(Icons.toc_rounded, color: c.textSecondary),
              title: 'Table of Contents',
              onTap: () {
                Navigator.pop(ctx);
                _showTableOfContents(context, article);
              },
            ),
          AthenaListTile(
            leading: Icon(Icons.edit_note_rounded, color: c.textSecondary),
            title: 'Highlights & Margin Notes',
            onTap: () {
              Navigator.pop(ctx);
              AnnotationsSheet.show(
                context,
                paperId: widget.paperId,
                paperTitle: widget.title ?? article?.title,
              );
            },
          ),
          AthenaListTile(
            leading: Icon(Icons.headphones_outlined, color: c.textSecondary),
            title: 'Audio Studio Brief',
            onTap: () {
              Navigator.pop(ctx);
              final encodedTitle = Uri.encodeComponent(
                  widget.title ?? article?.title ?? 'Paper');
              context.push(
                  '/create-audio?paperId=${widget.paperId}&title=$encodedTitle');
            },
          ),
          if (article != null && article.sourceUrl.isNotEmpty)
            AthenaListTile(
              leading: Icon(Icons.open_in_new_rounded, color: c.textSecondary),
              title: 'Original Web Article',
              onTap: () {
                Navigator.pop(ctx);
                launchUrl(Uri.parse(article.sourceUrl));
              },
            ),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final max = _scrollController.position.maxScrollExtent;
    if (max <= 0) return;
    final pct =
        (_scrollController.position.pixels / max).clamp(0.0, 1.0) * 100.0;
    if ((pct - _lastReportedProgress).abs() >= 10.0 || pct >= 95.0) {
      _lastReportedProgress = pct;
      ref
          .read(historyNotifierProvider.notifier)
          .recordProgress(widget.paperId, pct);
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    if (_lastReportedProgress > 0) {
      ref
          .read(historyNotifierProvider.notifier)
          .recordProgress(widget.paperId, _lastReportedProgress);
    }
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToSection(int index) {
    final key = _sectionKeys[index];
    if (key?.currentContext != null) {
      Scrollable.ensureVisible(
        key!.currentContext!,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    }
  }

  void _showTableOfContents(BuildContext context, ArticleContent article) {
    final t = context.athenaType;
    showAthenaSheet<void>(
      context: context,
      title: 'Table of contents',
      builder: (ctx) => Column(
        children: [
          for (var i = 0; i < article.sections.length; i++)
            AthenaListTile(
              title: article.sections[i].displayTitle,
              trailing: Text('#${i + 1}', style: t.caption),
              onTap: () {
                Navigator.pop(ctx);
                _scrollToSection(i);
              },
            ),
        ],
      ),
    );
  }

  ReaderThemeMode _activeMode(BuildContext context) =>
      _readerMode ??
      (Theme.of(context).brightness == Brightness.dark
          ? ReaderThemeMode.obsidian
          : ReaderThemeMode.light);

  void _showReadingSettings(BuildContext context) {
    final t = context.athenaType;
    showAthenaSheet<void>(
      context: context,
      title: 'Reading settings',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final currentMode = _activeMode(context);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Text Scale', style: t.label),
              const SizedBox(height: AthenaSpace.sm),
              Wrap(
                spacing: AthenaSpace.sm,
                runSpacing: AthenaSpace.sm,
                children: [
                  for (final (label, scale) in const [
                    ('Small', 0.85),
                    ('Normal', 1.0),
                    ('Large', 1.15),
                    ('Extra', 1.3),
                  ])
                    AthenaChip(
                      label: label,
                      selected: _fontScale == scale,
                      onTap: () {
                        setState(() => _fontScale = scale);
                        setSheetState(() {});
                      },
                    ),
                ],
              ),
              const SizedBox(height: AthenaSpace.lg),
              Text('Surface Palette', style: t.label),
              const SizedBox(height: AthenaSpace.sm),
              Wrap(
                spacing: AthenaSpace.sm,
                runSpacing: AthenaSpace.sm,
                children: [
                  _themeOption(context, 'Light', ReaderThemeMode.light,
                      currentMode, setSheetState),
                  _themeOption(context, 'Sepia', ReaderThemeMode.sepia,
                      currentMode, setSheetState),
                  _themeOption(context, 'Slate', ReaderThemeMode.slate,
                      currentMode, setSheetState),
                  _themeOption(context, 'Obsidian', ReaderThemeMode.obsidian,
                      currentMode, setSheetState),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _themeOption(BuildContext context, String label, ReaderThemeMode mode,
      ReaderThemeMode currentMode, StateSetter setSheetState) {
    final isSelected = mode == currentMode;
    final theme = ReaderTheme.of(mode);
    final accent = context.athenaColors.accent;
    return InkWell(
      onTap: () {
        setState(() => _readerMode = mode);
        setSheetState(() {});
      },
      borderRadius: AthenaRadius.pillAll,
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AthenaSpace.md, vertical: AthenaSpace.sm),
        decoration: BoxDecoration(
          color: theme.background,
          border: Border.all(
              color: isSelected ? accent : theme.border,
              width: isSelected ? 2 : 1),
          borderRadius: AthenaRadius.pillAll,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration:
                  BoxDecoration(color: theme.text, shape: BoxShape.circle),
            ),
            const SizedBox(width: AthenaSpace.sm),
            Text(label,
                style: context.athenaType.label.copyWith(color: theme.text)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    final t = context.athenaType;
    final readerTheme = ReaderTheme.of(_activeMode(context));
    final articleAsync = ref.watch(articleContentProvider(widget.paperId));
    final borderColor = readerTheme.border;

    return Scaffold(
      backgroundColor: readerTheme.background,
      appBar: AppBar(
        centerTitle: true,
        backgroundColor: readerTheme.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: AthenaIconButton(
          icon: Icons.close_rounded,
          size: 36,
          iconSize: 18,
          backgroundColor: Colors.transparent,
          borderColor: borderColor,
          iconColor: readerTheme.text,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text('Research Report',
            style: t.titleSm.copyWith(color: readerTheme.text)),
        actions: [
          Consumer(
            builder: (context, ref, _) {
              final count = ref
                      .watch(paperAnnotationsProvider(widget.paperId))
                      .valueOrNull
                      ?.length ??
                  0;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  AthenaIconButton(
                    icon: count > 0
                        ? Icons.edit_note_rounded
                        : Icons.edit_note_outlined,
                    size: 36,
                    iconSize: 20,
                    backgroundColor:
                        count > 0 ? c.accentSubtle : Colors.transparent,
                    borderColor: count > 0 ? c.accent : borderColor,
                    iconColor: count > 0 ? c.accent : readerTheme.text,
                    onPressed: () => AnnotationsSheet.show(
                      context,
                      paperId: widget.paperId,
                      paperTitle:
                          widget.title ?? articleAsync.valueOrNull?.title,
                    ),
                  ),
                  if (count > 0)
                    Positioned(
                      right: 0,
                      top: 2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: AthenaSpace.xs),
                        decoration: BoxDecoration(
                            color: c.accent,
                            borderRadius: AthenaRadius.pillAll),
                        child: Text('$count',
                            style: t.caption.copyWith(color: c.onAccent)),
                      ),
                    ),
                ],
              );
            },
          ),
          AthenaIconButton(
            icon: Icons.more_vert_rounded,
            size: 36,
            iconSize: 18,
            backgroundColor: Colors.transparent,
            borderColor: borderColor,
            iconColor: readerTheme.text,
            onPressed: () =>
                _showMoreActions(context, articleAsync.valueOrNull),
          ),
          const SizedBox(width: AthenaSpace.sm),
        ],
      ),
      body: ResearchSplitWorkspace(
        paperId: widget.paperId,
        paperTitle: widget.title ?? 'Research Article',
        mainPane: articleAsync.when(
          loading: () => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: c.accent),
                const SizedBox(height: AthenaSpace.lg),
                Text('Synthesizing Research Report…',
                    style: t.label.copyWith(color: readerTheme.muted)),
              ],
            ),
          ),
          error: (err, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AthenaSpace.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.error_outline_rounded, size: 40, color: c.danger),
                  const SizedBox(height: AthenaSpace.md),
                  Text('Unable to load report',
                      style: t.titleSm.copyWith(color: readerTheme.text)),
                  const SizedBox(height: AthenaSpace.sm),
                  Text(
                    err.toString(),
                    textAlign: TextAlign.center,
                    style: t.caption.copyWith(color: readerTheme.muted),
                  ),
                  const SizedBox(height: AthenaSpace.lg),
                  AthenaButton(
                    label: 'Try Again',
                    icon: Icons.refresh_rounded,
                    onPressed: () =>
                        ref.invalidate(articleContentProvider(widget.paperId)),
                  ),
                ],
              ),
            ),
          ),
          data: (article) {
            final body = t.body.copyWith(color: readerTheme.text, height: 1.6);
            return Stack(
              children: [
                MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(_fontScale)),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 720),
                      child: ListView(
                        controller: _scrollController,
                        padding: const EdgeInsets.fromLTRB(AthenaSpace.lg,
                            AthenaSpace.md, AthenaSpace.lg, 120),
                        children: [
                          Text(_formattedDate(),
                              style:
                                  t.caption.copyWith(color: readerTheme.muted)),
                          const SizedBox(height: AthenaSpace.sm),
                          Text(article.title,
                              style:
                                  t.headline.copyWith(color: readerTheme.text)),
                          const SizedBox(height: AthenaSpace.lg),
                          if (article.abstractText.isNotEmpty)
                            Text(
                              article.abstractText.length > 180
                                  ? '${article.abstractText.substring(0, 180).trim()}…'
                                  : article.abstractText,
                              style: t.body.copyWith(color: readerTheme.muted),
                            ),
                          const SizedBox(height: AthenaSpace.xl),
                          Text('Abstract',
                              style: t.label.copyWith(color: c.accent)),
                          const SizedBox(height: AthenaSpace.sm),
                          Text(
                            article.abstractText.isNotEmpty
                                ? article.abstractText
                                : 'No abstract available for this paper.',
                            style: body,
                          ),
                          const SizedBox(height: AthenaSpace.xl),
                          for (var i = 0; i < article.sections.length; i++)
                            Builder(builder: (context) {
                              final section = article.sections[i];
                              _sectionKeys[i] = GlobalKey();
                              final isCollapsed =
                                  _collapsedSections.contains(i);
                              return Container(
                                key: _sectionKeys[i],
                                margin: const EdgeInsets.only(
                                    bottom: AthenaSpace.xl),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    InkWell(
                                      onTap: () => setState(() {
                                        if (isCollapsed) {
                                          _collapsedSections.remove(i);
                                        } else {
                                          _collapsedSections.add(i);
                                        }
                                      }),
                                      borderRadius: AthenaRadius.smAll,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: AthenaSpace.xs),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              section.displayTitle
                                                  .toUpperCase(),
                                              style: t.label
                                                  .copyWith(color: c.accent),
                                            ),
                                            const SizedBox(
                                                width: AthenaSpace.xs),
                                            Icon(
                                              isCollapsed
                                                  ? Icons
                                                      .keyboard_arrow_right_rounded
                                                  : Icons
                                                      .keyboard_arrow_down_rounded,
                                              size: 16,
                                              color: c.accent,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    if (!isCollapsed) ...[
                                      const SizedBox(height: AthenaSpace.sm),
                                      AiFormattedText(
                                          text: section.content,
                                          baseStyle: body),
                                    ],
                                  ],
                                ),
                              );
                            }),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: AthenaSpace.lg,
                  right: AthenaSpace.lg,
                  bottom: AthenaSpace.md,
                  child: FloatingResearchPromptBar(
                    paperId: widget.paperId,
                    paperTitle: widget.title ?? article.title,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
