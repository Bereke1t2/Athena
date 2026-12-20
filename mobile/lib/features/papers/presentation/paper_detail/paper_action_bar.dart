import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/prefs/saved_papers.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../annotations/presentation/widgets/annotations_sheet.dart';
import '../../../collections/presentation/widgets/add_to_collection_sheet.dart';
import '../../../comparison/presentation/comparison_tray_notifier.dart';
import '../../domain/paper.dart';
import '../paper_export_modal.dart';
import 'paper_detail_actions.dart';

enum _MoreAction { compare, collection, export, notes, repository, share }

class PaperActionBar extends ConsumerWidget {
  const PaperActionBar({super.key, required this.paper});

  final PaperDetail paper;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.athenaColors;
    final isSaved =
        ref.watch(savedPapersProvider).any((p) => p.id == paper.summary.id);
    final hasPdf = paperPdfUrl(paper) != null;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surfaceBase,
        border: Border(top: BorderSide(color: c.borderSubtle)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AthenaSpace.lg, vertical: AthenaSpace.md),
          child: Row(
            children: [
              Expanded(
                child: AthenaButton(
                  label: hasPdf ? 'Open PDF' : 'Read Article',
                  icon: hasPdf
                      ? Icons.picture_as_pdf_rounded
                      : Icons.menu_book_rounded,
                  expand: true,
                  onPressed: () => readPaper(context, paper),
                ),
              ),
              const SizedBox(width: AthenaSpace.xs),
              AthenaIconButton(
                icon: Icons.chat_bubble_outline_rounded,
                tooltip: 'Ask AI',
                onPressed: () => openPaperChat(context, paper),
              ),
              AthenaIconButton(
                icon: Icons.headphones_outlined,
                tooltip: 'Listen',
                onPressed: () => openPaperAudio(context, paper),
              ),
              AthenaIconButton(
                icon: isSaved ? Icons.bookmark : Icons.bookmark_border,
                tooltip: isSaved ? 'Remove from saved' : 'Save for later',
                iconColor: isSaved ? c.accent : null,
                onPressed: () => toggleSaved(context, ref, paper),
              ),
              _MoreMenu(paper: paper),
            ],
          ),
        ),
      ),
    );
  }
}

class _MoreMenu extends ConsumerWidget {
  const _MoreMenu({required this.paper});

  final PaperDetail paper;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.athenaColors;
    final inTray =
        ref.watch(comparisonTrayProvider).containsPaper(paper.summary.id);
    final codeUrl = paperCodeUrl(paper);

    PopupMenuItem<_MoreAction> item(
        _MoreAction value, IconData icon, String label,
        {Color? color}) {
      return PopupMenuItem(
        value: value,
        child: Row(
          children: [
            Icon(icon, size: 20, color: color ?? c.textSecondary),
            const SizedBox(width: AthenaSpace.md),
            Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
          ],
        ),
      );
    }

    return PopupMenuButton<_MoreAction>(
      tooltip: 'More actions',
      padding: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: AthenaRadius.mdAll),
      icon: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: c.borderSubtle),
        ),
        child: Icon(Icons.more_horiz_rounded, size: 20, color: c.textPrimary),
      ),
      onSelected: (action) {
        switch (action) {
          case _MoreAction.compare:
            toggleCompare(context, ref, paper);
          case _MoreAction.collection:
            showAddToCollectionSheet(
              context,
              paperId: paper.summary.id,
              paperTitle: paper.title,
            );
          case _MoreAction.export:
            showPaperExportModal(context, paper);
          case _MoreAction.notes:
            AnnotationsSheet.show(
              context,
              paperId: paper.summary.id,
              paperTitle: paper.summary.title,
            );
          case _MoreAction.repository:
            if (codeUrl != null) openPaperLink(context, codeUrl);
          case _MoreAction.share:
            sharePaper(context, paper);
        }
      },
      itemBuilder: (_) => [
        item(
          _MoreAction.compare,
          inTray ? Icons.check_circle_rounded : Icons.compare_arrows_rounded,
          inTray ? 'In Comparison Tray' : 'Add to Compare Tray',
          color: inTray ? c.accent : null,
        ),
        item(_MoreAction.collection, Icons.folder_open_outlined,
            'Add to collection'),
        item(_MoreAction.export, Icons.format_quote_rounded, 'Cite & Export'),
        item(_MoreAction.notes, Icons.edit_note_rounded, 'Highlights & Notes'),
        if (codeUrl != null)
          item(_MoreAction.repository, Icons.code_rounded, 'View repository'),
        item(_MoreAction.share, Icons.share_outlined, 'Share'),
      ],
    );
  }
}
