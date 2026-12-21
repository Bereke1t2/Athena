import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../follows/domain/follow_models.dart';

class FollowedTopicsCard extends StatelessWidget {
  const FollowedTopicsCard({
    super.key,
    required this.topics,
    required this.onUnfollow,
    required this.onExploreTap,
  });

  final List<TopicFollow> topics;
  final void Function(String slug, String name) onUnfollow;
  final VoidCallback onExploreTap;

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    final c = context.athenaColors;

    return AthenaCard(
      padding: const EdgeInsets.all(AthenaSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Subscribed Areas', style: t.label),
              const SizedBox(width: AthenaSpace.sm),
              AthenaBadge(label: '${topics.length}'),
              const Spacer(),
              TextButton(
                  onPressed: onExploreTap, child: const Text('Browse All')),
            ],
          ),
          const SizedBox(height: AthenaSpace.md),
          if (topics.isNotEmpty)
            Wrap(
              spacing: AthenaSpace.sm,
              runSpacing: AthenaSpace.sm,
              children: [
                for (final topic in topics)
                  Material(
                    color: c.surfaceSunken,
                    shape:
                        StadiumBorder(side: BorderSide(color: c.borderSubtle)),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => context.push('/topics/${topic.topicSlug}'),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(AthenaSpace.md,
                            AthenaSpace.xs, AthenaSpace.xs, AthenaSpace.xs),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(topic.topicName, style: t.label),
                            const SizedBox(width: AthenaSpace.xs),
                            InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () =>
                                  onUnfollow(topic.topicSlug, topic.topicName),
                              child: Padding(
                                padding: const EdgeInsets.all(AthenaSpace.xs),
                                child: Icon(Icons.close_rounded,
                                    size: 16, color: c.textSecondary),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AthenaSpace.xl),
              decoration: BoxDecoration(
                  color: c.surfaceSunken, borderRadius: AthenaRadius.mdAll),
              child: Column(
                children: [
                  Icon(Icons.category_outlined, size: 32, color: c.textMuted),
                  const SizedBox(height: AthenaSpace.sm),
                  Text('No topics followed yet', style: t.label),
                  const SizedBox(height: AthenaSpace.xs),
                  Text(
                    'Subscribe to topics to personalize your feed and research digest.',
                    textAlign: TextAlign.center,
                    style: t.caption,
                  ),
                  const SizedBox(height: AthenaSpace.lg),
                  AthenaButton(
                    label: 'Explore Topics',
                    icon: Icons.add_rounded,
                    size: AthenaButtonSize.sm,
                    onPressed: onExploreTap,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
