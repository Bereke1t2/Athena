import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/annotation.dart';

class HighlightCard extends StatelessWidget {
  const HighlightCard({super.key, required this.item, required this.onDelete});

  final UserAnnotation item;
  final Future<void> Function() onDelete;

  Future<void> _confirmDelete(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete highlight?'),
        content: const Text(
            'Are you sure you want to remove this highlight and note?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Delete',
                style: TextStyle(color: ctx.athenaColors.danger)),
          ),
        ],
      ),
    );
    if (confirm == true) await onDelete();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    final c = context.athenaColors;
    final venueMeta = [
      if (item.paperVenue.isNotEmpty) item.paperVenue,
      if (item.paperYear != null) '${item.paperYear}',
    ].join(' · ');

    return AthenaCard(
      padding: const EdgeInsets.all(AthenaSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: AthenaRadius.smAll,
            onTap: () => context.push('/papers/${item.paperId}'),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    item.paperTitle.isNotEmpty
                        ? item.paperTitle
                        : 'Research Paper',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.body.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: AthenaSpace.sm),
                Icon(Icons.arrow_forward_ios_rounded,
                    size: 12, color: c.textMuted),
              ],
            ),
          ),
          if (venueMeta.isNotEmpty) ...[
            const SizedBox(height: AthenaSpace.xs),
            Text(venueMeta, style: t.caption),
          ],
          const SizedBox(height: AthenaSpace.md),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AthenaSpace.md),
            decoration: BoxDecoration(
              color: Color(item.color.tintHex),
              borderRadius: AthenaRadius.mdAll,
              border: Border(
                  left:
                      BorderSide(color: Color(item.color.colorHex), width: 4)),
            ),
            child: Text(
              item.selectedText,
              style: t.bodySm.copyWith(
                color: c.textPrimary,
                fontStyle: FontStyle.italic,
                height: 1.5,
              ),
            ),
          ),
          if (item.note.isNotEmpty) ...[
            const SizedBox(height: AthenaSpace.sm),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AthenaSpace.md),
              decoration: BoxDecoration(
                  color: c.surfaceSunken, borderRadius: AthenaRadius.smAll),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.edit_note_rounded,
                      size: 18, color: c.textSecondary),
                  const SizedBox(width: AthenaSpace.sm),
                  Expanded(child: Text(item.note, style: t.bodySm)),
                ],
              ),
            ),
          ],
          const SizedBox(height: AthenaSpace.sm),
          Row(
            children: [
              AthenaBadge(label: 'Page ${item.pageNumber}'),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.copy_rounded, size: 18),
                tooltip: 'Copy quote',
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: item.selectedText));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Quote copied to clipboard'),
                      duration: Duration(seconds: 2),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded, size: 20),
                tooltip: 'Delete highlight',
                onPressed: () => _confirmDelete(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
