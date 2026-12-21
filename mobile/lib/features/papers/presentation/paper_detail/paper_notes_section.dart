import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../annotations/presentation/widgets/annotations_sheet.dart';
import '../../domain/paper.dart';

class PaperNotesSection extends StatelessWidget {
  const PaperNotesSection({super.key, required this.paper});

  final PaperDetail paper;

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    return AthenaCard(
      padding: const EdgeInsets.symmetric(
          horizontal: AthenaSpace.md, vertical: AthenaSpace.xs),
      child: AthenaListTile(
        title: 'Highlights & Notes',
        subtitle: 'Your highlights and margin notes on this paper',
        leading: Icon(Icons.edit_note_rounded, color: c.accent),
        trailing: Icon(Icons.chevron_right_rounded, color: c.textMuted),
        onTap: () => AnnotationsSheet.show(
          context,
          paperId: paper.summary.id,
          paperTitle: paper.summary.title,
        ),
      ),
    );
  }
}
