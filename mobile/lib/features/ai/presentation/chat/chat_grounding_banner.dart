import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';

class ChatGroundingBanner extends StatelessWidget {
  const ChatGroundingBanner({
    super.key,
    required this.title,
    required this.isCollection,
    required this.onSwitch,
  });

  final String title;
  final bool isCollection;
  final VoidCallback? onSwitch;

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    final t = context.athenaType;
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AthenaSpace.lg, vertical: AthenaSpace.xs),
      child: AthenaCard(
        onTap: onSwitch,
        padding: const EdgeInsets.symmetric(
            horizontal: AthenaSpace.md, vertical: AthenaSpace.sm),
        radius: AthenaRadius.md,
        child: Row(
          children: [
            Icon(
              isCollection
                  ? Icons.folder_special_rounded
                  : Icons.verified_rounded,
              size: 18,
              color: c.textSecondary,
            ),
            const SizedBox(width: AthenaSpace.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Text(
                        isCollection
                            ? 'COLLECTION GROUNDING'
                            : 'ACTIVE GROUNDING',
                        style: t.caption,
                      ),
                      const SizedBox(width: AthenaSpace.sm),
                      AthenaBadge(
                        label: isCollection ? 'Multi-paper RAG' : 'RAG',
                        tone: AthenaBadgeTone.openAccess,
                      ),
                    ],
                  ),
                  const SizedBox(height: AthenaSpace.xs),
                  Text(
                    title.isNotEmpty
                        ? title
                        : 'Tap to select paper from library or feed',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.label
                        .copyWith(color: title.isNotEmpty ? null : c.accent),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AthenaSpace.sm),
            Icon(
              isCollection
                  ? Icons.collections_bookmark_rounded
                  : Icons.swap_horiz_rounded,
              size: 18,
              color: c.textMuted,
            ),
            const SizedBox(width: AthenaSpace.xs),
            Text(isCollection ? 'Collection' : 'Switch', style: t.caption),
          ],
        ),
      ),
    );
  }
}
