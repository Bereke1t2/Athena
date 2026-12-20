import 'package:flutter/material.dart';

import '../../../../core/prefs/saved_papers.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/comparison_tray_models.dart';
import 'comparison_paper_id_field.dart';
import 'comparison_selectable_row.dart';

class ComparisonInsufficientView extends StatelessWidget {
  const ComparisonInsufficientView({
    super.key,
    required this.selectedIds,
    required this.tray,
    required this.saved,
    required this.idController,
    required this.onAdd,
    required this.onRemove,
    required this.onAddAllFromTray,
  });

  final List<String> selectedIds;
  final ComparisonTrayState tray;
  final List<SavedPaper> saved;
  final TextEditingController idController;
  final ValueChanged<String> onAdd;
  final ValueChanged<String> onRemove;
  final VoidCallback onAddAllFromTray;

  void _toggle(String id) =>
      selectedIds.contains(id) ? onRemove(id) : onAdd(id);

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    final t = context.athenaType;
    return ListView(
      padding: const EdgeInsets.all(AthenaSpace.xl),
      children: [
        AthenaCard(
          padding: const EdgeInsets.all(AthenaSpace.xl),
          child: Column(
            children: [
              Icon(Icons.compare_arrows_rounded,
                  size: 32, color: c.textSecondary),
              const SizedBox(height: AthenaSpace.md),
              Text('Select Papers to Compare', style: t.titleSm),
              const SizedBox(height: AthenaSpace.sm),
              Text(
                'Choose at least 2 papers (up to 4) to generate an AI comparative matrix, finding consensus points and methodological divergences.',
                textAlign: TextAlign.center,
                style: t.bodySm,
              ),
              const SizedBox(height: AthenaSpace.lg),
              ComparisonPaperIdField(
                controller: idController,
                buttonLabel: 'Add Paper',
                onSubmit: (v) {
                  idController.clear();
                  onAdd(v);
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: AthenaSpace.xl),
        if (tray.items.isNotEmpty) ...[
          SectionHeader(
            title: 'Papers in comparison tray',
            actionLabel:
                tray.items.any((it) => !selectedIds.contains(it.paperId))
                    ? 'Add All from Tray'
                    : null,
            onAction: onAddAllFromTray,
          ),
          for (final item in tray.items)
            ComparisonSelectableRow(
              title: item.title.isEmpty ? 'Untitled Paper' : item.title,
              subtitle: [
                if (item.venue.isNotEmpty) item.venue,
                if (item.year > 0) '${item.year}',
              ].join(' · '),
              selected: selectedIds.contains(item.paperId),
              onTap: () => _toggle(item.paperId),
            ),
          const SizedBox(height: AthenaSpace.xl),
        ],
        if (saved.isNotEmpty) ...[
          const SectionHeader(title: 'Saved papers for comparison'),
          for (final p in saved)
            ComparisonSelectableRow(
              title: p.title,
              subtitle:
                  '${p.venue.isNotEmpty ? p.venue : "arXiv"} · ${p.year > 0 ? p.year : "Recent"}',
              selected: selectedIds.contains(p.id),
              onTap: () => _toggle(p.id),
            ),
        ],
      ],
    );
  }
}
