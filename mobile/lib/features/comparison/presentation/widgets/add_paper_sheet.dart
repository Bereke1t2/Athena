import 'package:flutter/material.dart';

import '../../../../core/prefs/saved_papers.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/comparison_tray_models.dart';
import 'comparison_paper_id_field.dart';

Future<void> showAddPaperSheet(
  BuildContext context, {
  required List<SavedPaper> saved,
  required List<ComparisonTrayItem> tray,
  required ValueChanged<String> onAdd,
}) {
  final inputCtrl = TextEditingController();
  return showAthenaSheet<void>(
    context: context,
    title: 'Add Paper to Comparison',
    scrollable: false,
    builder: (ctx) {
      void pick(String id) {
        Navigator.pop(ctx);
        onAdd(id);
      }

      final c = ctx.athenaColors;
      final t = ctx.athenaType;
      return ConstrainedBox(
        constraints:
            BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.6),
        child: ListView(
          shrinkWrap: true,
          children: [
            ComparisonPaperIdField(
                controller: inputCtrl, buttonLabel: 'Add', onSubmit: pick),
            const SizedBox(height: AthenaSpace.lg),
            if (tray.isNotEmpty) ...[
              const SectionHeader(title: 'From comparison tray'),
              for (final p in tray)
                AthenaListTile(
                  title: p.title.isEmpty ? 'Untitled Paper' : p.title,
                  subtitle: [
                    if (p.venue.isNotEmpty) p.venue,
                    if (p.year > 0) '${p.year}',
                  ].join(' · '),
                  trailing: Icon(Icons.add_circle_outline_rounded,
                      size: 20, color: c.accent),
                  onTap: () => pick(p.paperId),
                ),
              const SizedBox(height: AthenaSpace.md),
            ],
            if (saved.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AthenaSpace.xl),
                child: Text(
                  'No additional saved papers available. Save papers to your library to easily compare them.',
                  textAlign: TextAlign.center,
                  style: t.bodySm,
                ),
              )
            else
              for (final p in saved)
                AthenaListTile(
                  title: p.title,
                  trailing: Icon(Icons.add_circle_outline_rounded,
                      size: 20, color: c.textSecondary),
                  onTap: () => pick(p.id),
                ),
          ],
        ),
      );
    },
  );
}
