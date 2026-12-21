import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/prefs/prefs_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/athena_top_bar.dart';
import '../../../core/widgets/ui/ui.dart';
import '../../auth/presentation/auth_notifier.dart';
import '../../follows/presentation/follows_notifier.dart';
import 'widgets/followed_topics_card.dart';
import 'widgets/profile_settings_tile.dart';
import 'widgets/profile_user_card.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('Are you sure you want to sign out of Athena?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Sign Out',
                style: TextStyle(color: ctx.athenaColors.danger)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ref.read(authNotifierProvider.notifier).logout();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Logged out successfully')),
        );
      }
    }
  }

  Future<void> _deleteAccount(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Account?'),
        content: const Text(
          'This action is permanent and cannot be undone. All your bookmarks, reading history, and account settings will be erased.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Delete Permanently',
              style: TextStyle(
                  color: ctx.athenaColors.danger, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await ref.read(authNotifierProvider.notifier).deleteAccount();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Account deleted successfully')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to delete account: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final darkOn = Theme.of(context).brightness == Brightness.dark;
    final c = context.athenaColors;
    final authState = ref.watch(authNotifierProvider);
    final followsState = ref.watch(followsNotifierProvider);

    return AthenaScaffold(
      appBar: const AthenaTopBar(title: 'Profile & Settings'),
      body: ListView(
        padding: const EdgeInsets.symmetric(
            horizontal: AthenaSpace.lg, vertical: AthenaSpace.lg),
        children: [
          ProfileUserCard(
              user: authState.isAuthenticated ? authState.user : null),
          const SizedBox(height: AthenaSpace.xl),
          const SectionHeader(title: 'Preferences and research'),
          ProfileSettingsTile(
            icon: Icons.bookmark_rounded,
            title: 'Saved Library',
            subtitle: 'Access bookmarked papers and reading queue',
            onTap: () => context.push('/saved'),
          ),
          ProfileSettingsTile(
            icon: Icons.sd_storage_rounded,
            title: 'Downloads & Storage',
            subtitle: 'Manage cached PDFs, offline flight mode, and disk space',
            onTap: () => context.push('/storage'),
          ),
          ProfileSettingsTile(
            icon: Icons.auto_stories_rounded,
            title: 'Research Digest',
            subtitle: 'Personalized executive briefing and topic velocity',
            onTap: () => context.push('/digest'),
          ),
          ProfileSettingsTile(
            icon: Icons.brightness_6_rounded,
            title: 'Appearance',
            subtitle: darkOn ? 'Dark theme' : 'Light theme',
            trailing: Switch(
              value: darkOn,
              activeTrackColor: c.accent,
              onChanged: (_) =>
                  ref.read(appThemeModeProvider.notifier).toggle(),
            ),
          ),
          const SizedBox(height: AthenaSpace.xl),
          const SectionHeader(title: 'FOLLOWED TOPICS'),
          FollowedTopicsCard(
            topics: followsState.followedTopics,
            onUnfollow: (slug, name) => ref
                .read(followsNotifierProvider.notifier)
                .toggleTopicFollow(slug, name),
            onExploreTap: () => context.push('/topics'),
          ),
          if (authState.isAuthenticated) ...[
            const SizedBox(height: AthenaSpace.xl),
            const SectionHeader(title: 'Account'),
            ProfileSettingsTile(
              icon: Icons.logout_rounded,
              title: 'Sign Out',
              subtitle: 'Log out of this device',
              onTap: () => _signOut(context, ref),
            ),
            ProfileSettingsTile(
              icon: Icons.delete_forever_rounded,
              title: 'Delete Account',
              subtitle: 'Permanently remove your account and data',
              destructive: true,
              onTap: () => _deleteAccount(context, ref),
            ),
          ],
        ],
      ),
    );
  }
}
