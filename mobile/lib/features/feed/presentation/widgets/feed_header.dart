import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/prefs/prefs_providers.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/athena_branding.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../notifications/presentation/notifications_notifier.dart';
import '../../../papers/domain/paper.dart';

class FeedHeader extends ConsumerWidget {
  const FeedHeader({super.key, this.firstPaper});

  final PaperSummary? firstPaper;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.athenaColors;
    final unread = ref.watch(notificationsNotifierProvider).unreadCount;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AthenaSpace.lg, AthenaSpace.md, AthenaSpace.lg, AthenaSpace.xs),
      child: Row(
        children: [
          AthenaIconButton(
            icon: Icons.menu_rounded,
            tooltip: 'Navigation',
            onPressed: () => context.push('/profile'),
          ),
          const Expanded(
              child: Center(child: AthenaEditorialBrandMark(title: 'ATHENA'))),
          AthenaIconButton(
            icon: Icons.chat_bubble_outline_rounded,
            tooltip: 'Research Chat',
            iconSize: 18,
            onPressed: () {
              final paper = firstPaper;
              if (paper != null) {
                context.push(
                    '/papers/${paper.id}/chat?title=${Uri.encodeComponent(paper.title)}');
              } else {
                context.push('/chat');
              }
            },
          ),
          Stack(
            clipBehavior: Clip.none,
            children: [
              AthenaIconButton(
                icon: Icons.notifications_none_rounded,
                tooltip: 'Notifications',
                iconSize: 18,
                onPressed: () => context.push('/notifications'),
              ),
              if (unread > 0)
                Positioned(
                  right: 2,
                  top: 0,
                  child: IgnorePointer(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: AthenaSpace.xs),
                      constraints:
                          const BoxConstraints(minWidth: 16, minHeight: 16),
                      decoration: BoxDecoration(
                          color: c.accent, shape: BoxShape.circle),
                      child: Center(
                        child: Text(
                          '$unread',
                          style: context.athenaType.caption
                              .copyWith(color: c.onAccent, height: 1),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          AthenaIconButton(
            icon: Icons.contrast_rounded,
            tooltip: 'Toggle theme',
            iconSize: 18,
            onPressed: () => ref.read(appThemeModeProvider.notifier).toggle(),
          ),
        ],
      ),
    );
  }
}
