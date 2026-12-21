import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/athena_top_bar.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/ui/ui.dart';
import 'notifications_notifier.dart';
import 'widgets/notification_tile.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(notificationsNotifierProvider);
    final notifier = ref.read(notificationsNotifierProvider.notifier);

    return AthenaScaffold(
      appBar: AthenaTopBar(
        title: 'Notifications',
        actions: [
          if (state.unreadCount > 0)
            AthenaCircularIconButton(
              icon: Icons.done_all_rounded,
              tooltip: 'Mark all read',
              onPressed: () => notifier.markAllAsRead(),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => notifier.loadNotifications(),
        child: state.notifications.isEmpty
            ? (state.isLoading
                ? const Center(child: CircularProgressIndicator())
                : const EmptyView(
                    icon: Icons.notifications_none_rounded,
                    title: 'No notifications yet',
                    subtitle:
                        'When new papers match your followed topics or authors, you will see alerts here.',
                  ))
            : ListView.separated(
                padding: const EdgeInsets.symmetric(
                    horizontal: AthenaSpace.lg, vertical: AthenaSpace.md),
                itemCount: state.notifications.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AthenaSpace.sm),
                itemBuilder: (context, i) {
                  final n = state.notifications[i];
                  final paperId = n.data['paper_id'] as String?;
                  return NotificationTile(
                    type: n.type,
                    title: n.title,
                    body: n.body,
                    isUnread: !n.isRead,
                    onTap: () {
                      if (!n.isRead) notifier.markAsRead(n.id);
                      if (n.type == 'digest') {
                        context.push('/digest');
                      } else if (paperId != null && paperId.isNotEmpty) {
                        context.push('/papers/$paperId');
                      }
                    },
                  );
                },
              ),
      ),
    );
  }
}
