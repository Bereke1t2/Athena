import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/collection.dart';
import '../collections_notifier.dart';
import 'collection_colors.dart';

class CollectionCard extends ConsumerWidget {
  const CollectionCard({super.key, required this.collection});

  final Collection collection;

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Collection?'),
        content:
            Text('Delete "${collection.name}"? Papers will not be deleted.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel')),
          AthenaButton(
            label: 'Delete',
            size: AthenaButtonSize.sm,
            variant: AthenaButtonVariant.danger,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ref
          .read(collectionsProvider.notifier)
          .deleteCollection(collection.id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.athenaType;
    final c = context.athenaColors;
    final col = collection;
    final tint = parseCollectionColor(col.color);

    return AthenaCard(
      onTap: () => context.push('/collections/${col.id}'),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
                color: tint.withValues(alpha: 0.14),
                borderRadius: AthenaRadius.mdAll),
            child: Icon(Icons.folder_rounded, color: tint, size: 22),
          ),
          const SizedBox(width: AthenaSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(col.name, style: t.titleSm)),
                    if (!col.userRole.isOwner) ...[
                      AthenaBadge(
                          label: col.userRole.label,
                          icon: Icons.people_outline),
                      const SizedBox(width: AthenaSpace.xs),
                    ],
                    if (col.isPublic)
                      const AthenaBadge(
                          label: 'Public', tone: AthenaBadgeTone.openAccess),
                  ],
                ),
                if (col.description.isNotEmpty) ...[
                  const SizedBox(height: AthenaSpace.xs),
                  Text(col.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.bodySm),
                ],
                const SizedBox(height: AthenaSpace.sm),
                Text(
                    '${col.paperCount} ${col.paperCount == 1 ? "paper" : "papers"}',
                    style: t.caption),
              ],
            ),
          ),
          if (col.userRole.isOwner)
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert_rounded,
                  size: 20, color: c.textSecondary),
              onSelected: (val) {
                if (val == 'delete') _confirmDelete(context, ref);
              },
              itemBuilder: (ctx) => [
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline, size: 20, color: c.danger),
                      const SizedBox(width: AthenaSpace.sm),
                      Text('Delete', style: TextStyle(color: c.danger)),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
