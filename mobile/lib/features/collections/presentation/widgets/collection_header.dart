import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/collection.dart';
import 'collection_colors.dart';

class CollectionHeader extends StatelessWidget {
  const CollectionHeader({
    super.key,
    required this.collection,
    required this.paperCount,
    required this.onAsk,
    required this.onMembers,
    required this.onExport,
  });

  final Collection collection;
  final int paperCount;
  final VoidCallback onAsk;
  final VoidCallback onMembers;
  final VoidCallback onExport;

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    final col = collection;
    return AthenaCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                    color: parseCollectionColor(col.color),
                    shape: BoxShape.circle),
              ),
              const SizedBox(width: AthenaSpace.sm),
              Expanded(child: Text(col.name, style: t.title)),
              if (!col.userRole.isOwner) AthenaBadge(label: col.userRole.label),
              if (col.isPublic) ...[
                const SizedBox(width: AthenaSpace.xs),
                const AthenaBadge(
                    label: 'Public', tone: AthenaBadgeTone.openAccess),
              ],
            ],
          ),
          if (col.description.isNotEmpty) ...[
            const SizedBox(height: AthenaSpace.sm),
            Text(col.description, style: t.bodySm),
          ],
          const SizedBox(height: AthenaSpace.md),
          Text('$paperCount ${paperCount == 1 ? "paper" : "papers"}',
              style: t.caption),
          const SizedBox(height: AthenaSpace.sm),
          Wrap(
            spacing: AthenaSpace.sm,
            children: [
              AthenaButton(
                label: 'Ask AI',
                icon: Icons.auto_awesome_rounded,
                size: AthenaButtonSize.sm,
                onPressed: onAsk,
              ),
              AthenaButton(
                label: 'Members',
                icon: Icons.group_outlined,
                size: AthenaButtonSize.sm,
                variant: AthenaButtonVariant.secondary,
                onPressed: onMembers,
              ),
              AthenaButton(
                label: 'Export',
                icon: Icons.share_outlined,
                size: AthenaButtonSize.sm,
                variant: AthenaButtonVariant.secondary,
                onPressed: onExport,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
