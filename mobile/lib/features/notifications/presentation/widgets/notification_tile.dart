import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';

class NotificationTile extends StatelessWidget {
  const NotificationTile({
    super.key,
    required this.type,
    required this.title,
    required this.body,
    required this.isUnread,
    required this.onTap,
  });

  final String type;
  final String title;
  final String? body;
  final bool isUnread;
  final VoidCallback onTap;

  IconData get _icon => switch (type) {
        'new_papers_topic' => Icons.category_rounded,
        'new_papers_author' => Icons.person_outline_rounded,
        'digest' => Icons.auto_stories_rounded,
        _ => Icons.info_outline_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    final c = context.athenaColors;
    return AthenaCard(
      onTap: onTap,
      color: isUnread ? c.surfaceBase : c.surfaceLowest,
      padding: const EdgeInsets.all(AthenaSpace.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(AthenaSpace.sm),
            decoration: BoxDecoration(
                color: c.surfaceSunken, borderRadius: AthenaRadius.mdAll),
            child: Icon(_icon, size: 20, color: c.textSecondary),
          ),
          const SizedBox(width: AthenaSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: t.label.copyWith(
                          fontWeight:
                              isUnread ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ),
                    if (isUnread)
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                            color: c.accent, shape: BoxShape.circle),
                      ),
                  ],
                ),
                if (body != null && body!.isNotEmpty) ...[
                  const SizedBox(height: AthenaSpace.xs),
                  Text(body!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.bodySm),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
