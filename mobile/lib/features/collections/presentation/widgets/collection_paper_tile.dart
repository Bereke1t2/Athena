import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/collection.dart';

class CollectionPaperTile extends StatelessWidget {
  const CollectionPaperTile(
      {super.key,
      required this.item,
      required this.canEdit,
      required this.onRemove});

  final CollectionPaper item;
  final bool canEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    final c = context.athenaColors;
    final paper = item.paper;
    return AthenaCard(
      onTap: () => context.push('/papers/${paper.id}'),
      padding: const EdgeInsets.all(AthenaSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                  child: Text(paper.title,
                      style: t.body.copyWith(fontWeight: FontWeight.w600))),
              if (canEdit)
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline, size: 20),
                  color: c.textMuted,
                  tooltip: 'Remove from collection',
                  onPressed: onRemove,
                ),
            ],
          ),
          const SizedBox(height: AthenaSpace.xs),
          Text(
            '${paper.venueName.isNotEmpty ? paper.venueName : "Research"} · ${paper.year > 0 ? paper.year : "Recent"}',
            style: t.caption,
          ),
          if (item.note.isNotEmpty) ...[
            const SizedBox(height: AthenaSpace.sm),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AthenaSpace.sm),
              decoration: BoxDecoration(
                  color: c.surfaceSunken, borderRadius: AthenaRadius.smAll),
              child: Row(
                children: [
                  Icon(Icons.edit_note_rounded,
                      size: 16, color: c.textSecondary),
                  const SizedBox(width: AthenaSpace.sm),
                  Expanded(
                      child: Text(item.note,
                          style:
                              t.bodySm.copyWith(fontStyle: FontStyle.italic))),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
