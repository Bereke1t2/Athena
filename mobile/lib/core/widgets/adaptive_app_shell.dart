import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../features/comparison/presentation/widgets/comparison_tray_bar.dart';
import '../../features/papers/presentation/widgets/mini_audio_player.dart';
import '../theme/app_theme.dart';
import 'command_palette_dialog.dart';
import 'ui/ui.dart';

/// Breakpoint for switching between mobile bottom navigation and wide-screen navigation rail.
const double kTabletBreakpoint = 720.0;

/// Max content width for wide/desktop viewports to maintain comfortable reading ergonomics.
const double kMaxContentWidth = 1200.0;

/// Adaptive application shell providing responsive layout:
/// - NavigationRail on wider viewports (tablet, desktop, web: >= 720px) with centered content.
/// - NavigationBar docked at bottom on standard mobile viewports (< 720px).
class AdaptiveAppShell extends StatelessWidget {
  const AdaptiveAppShell({
    super.key,
    required this.shell,
  });

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= kTabletBreakpoint;

    final content = isWide ? _buildWideLayout(context) : _buildMobileLayout(context);

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true): () {
          CommandPaletteDialog.show(context);
        },
        const SingleActivator(LogicalKeyboardKey.keyK, control: true): () {
          CommandPaletteDialog.show(context);
        },
      },
      child: Focus(
        autofocus: true,
        child: content,
      ),
    );
  }

  Widget _buildWideLayout(BuildContext context) {
    final colors = context.athenaColors;

    return Scaffold(
      body: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              color: colors.surfaceBase,
              border: Border(
                right: BorderSide(
                  color: colors.borderSubtle,
                  width: 1.0,
                ),
              ),
            ),
            child: SafeArea(
              child: NavigationRail(
                selectedIndex: shell.currentIndex,
                onDestinationSelected: shell.goBranch,
                labelType: NavigationRailLabelType.all,
                backgroundColor: Colors.transparent,
                indicatorColor: colors.accentSubtle,
                leading: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16.0),
                  child: Column(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: context.athenaColors.accent.withValues(alpha: 0.12),
                          border: Border.all(
                            color: context.athenaColors.accent.withValues(alpha: 0.3),
                            width: 1.5,
                          ),
                        ),
                        child: Icon(
                          Icons.auto_awesome,
                          color: context.athenaColors.accent,
                          size: 20,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'ATHENA',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2,
                          color: context.athenaColors.accent,
                        ),
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: () => CommandPaletteDialog.show(context),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: colors.surfaceSunken,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: colors.borderSubtle,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.search_rounded,
                                size: 14,
                                color: colors.textSecondary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '⌘K',
                                style: context.athenaType.caption.copyWith(fontWeight: FontWeight.w600, color: colors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                destinations: const [
                  NavigationRailDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home_rounded),
                    label: Text('Feed'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.description_outlined),
                    selectedIcon: Icon(Icons.description_rounded),
                    label: Text('Search'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.category_outlined),
                    selectedIcon: Icon(Icons.category_rounded),
                    label: Text('Topics'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.auto_stories_outlined),
                    selectedIcon: Icon(Icons.auto_stories_rounded),
                    label: Text('Digest'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.local_library_outlined),
                    selectedIcon: Icon(Icons.local_library_rounded),
                    label: Text('Library'),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
                      child: shell,
                    ),
                  ),
                ),
                const AthenaDock(children: [ComparisonTrayBar(), MiniAudioPlayer()]),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileLayout(BuildContext context) {
    final colors = context.athenaColors;
    return Scaffold(
      body: shell,
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AthenaDock(children: [ComparisonTrayBar(), MiniAudioPlayer()]),
          Container(
            decoration: BoxDecoration(
              color: colors.surfaceBase,
              border: Border(
                top: BorderSide(
                  color: colors.borderSubtle,
                  width: 1.0,
                ),
              ),
            ),
            child: SafeArea(
              top: false,
              child: NavigationBar(
                selectedIndex: shell.currentIndex,
                onDestinationSelected: shell.goBranch,
                backgroundColor: Colors.transparent,
                indicatorColor: colors.accentSubtle,
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home_rounded),
                    label: 'Feed',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.description_outlined),
                    selectedIcon: Icon(Icons.description_rounded),
                    label: 'Search',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.category_outlined),
                    selectedIcon: Icon(Icons.category_rounded),
                    label: 'Topics',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.auto_stories_outlined),
                    selectedIcon: Icon(Icons.auto_stories_rounded),
                    label: 'Digest',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.local_library_outlined),
                    selectedIcon: Icon(Icons.local_library_rounded),
                    label: 'Library',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
