import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/topic.dart';

class TopicTile extends StatelessWidget {
  const TopicTile({
    super.key,
    required this.topic,
    required this.isFollowed,
    required this.onToggleFollow,
  });

  final Topic topic;
  final bool isFollowed;
  final VoidCallback onToggleFollow;

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    final c = context.athenaColors;
    final parent = topic.parentName;

    return Card(
      margin: const EdgeInsets.symmetric(
          horizontal: AthenaSpace.lg, vertical: AthenaSpace.xs),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/topics/${topic.slug}'),
        child: Padding(
          padding: const EdgeInsets.all(AthenaSpace.md),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                    color: c.surfaceSunken, borderRadius: AthenaRadius.mdAll),
                child: Icon(
                  topic.isField
                      ? Icons.auto_awesome_mosaic_rounded
                      : Icons.label_outline_rounded,
                  size: 20,
                  color: c.textSecondary,
                ),
              ),
              const SizedBox(width: AthenaSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(topic.name,
                        style: t.body.copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(height: AthenaSpace.xs),
                    Row(
                      children: [
                        if (parent != null && parent.isNotEmpty) ...[
                          AthenaBadge(label: parent),
                          const SizedBox(width: AthenaSpace.sm),
                        ],
                        Expanded(
                          child: Text(
                            topic.isField
                                ? '${topic.paperCountEstimate} papers indexed'
                                : '${topic.paperCountEstimate} papers',
                            overflow: TextOverflow.ellipsis,
                            style: t.caption,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AthenaSpace.sm),
              FollowTopicButton(
                  isFollowed: isFollowed, onPressed: onToggleFollow),
            ],
          ),
        ),
      ),
    );
  }
}

class FollowTopicButton extends StatelessWidget {
  const FollowTopicButton(
      {super.key, required this.isFollowed, required this.onPressed});

  final bool isFollowed;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return AthenaButton(
      label: isFollowed ? 'Following' : 'Follow',
      icon: isFollowed ? Icons.check_rounded : Icons.add_rounded,
      size: AthenaButtonSize.sm,
      variant: isFollowed
          ? AthenaButtonVariant.ghost
          : AthenaButtonVariant.secondary,
      onPressed: onPressed,
    );
  }
}
