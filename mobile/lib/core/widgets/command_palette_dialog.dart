import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../prefs/user_preferences.dart';
import '../theme/app_theme.dart';

class _CommandItem {
  const _CommandItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.route,
    this.keywords = const [],
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String route;
  final List<String> keywords;

  bool matches(String query) {
    if (query.isEmpty) return true;
    final q = query.toLowerCase();
    if (title.toLowerCase().contains(q)) return true;
    if (subtitle.toLowerCase().contains(q)) return true;
    return keywords.any((k) => k.toLowerCase().contains(q));
  }
}

/// Global command palette spotlight dialog (Cmd+K / Ctrl+K).
/// Provides instant keyboard-driven navigation, recent queries, and search dispatch.
class CommandPaletteDialog extends StatefulWidget {
  const CommandPaletteDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.65),
      builder: (ctx) => const CommandPaletteDialog(),
    );
  }

  @override
  State<CommandPaletteDialog> createState() => _CommandPaletteDialogState();
}

class _CommandPaletteDialogState extends State<CommandPaletteDialog> {
  final _inputController = TextEditingController();
  final _focusNode = FocusNode();

  static const List<_CommandItem> _destinations = [
    _CommandItem(
      title: 'Home Research Feed',
      subtitle: 'Explore latest publications, recommendations, and field updates',
      icon: Icons.home_rounded,
      route: '/',
      keywords: ['feed', 'home', 'latest', 'discover'],
    ),
    _CommandItem(
      title: 'Search Corpus & Web',
      subtitle: 'Hybrid AI, vector semantics, and live federated search',
      icon: Icons.search_rounded,
      route: '/search',
      keywords: ['search', 'find', 'query', 'arxiv', 'lookup'],
    ),
    _CommandItem(
      title: 'Taxonomy & Fields',
      subtitle: 'Browse 300+ research fields, hierarchical topics, and subdisciplines',
      icon: Icons.category_rounded,
      route: '/topics',
      keywords: ['topics', 'fields', 'disciplines', 'categories'],
    ),
    _CommandItem(
      title: 'Weekly Research Digest',
      subtitle: 'Personalized editorial literature synthesis and audio briefing',
      icon: Icons.auto_stories_rounded,
      route: '/digest',
      keywords: ['digest', 'weekly', 'briefing', 'audio', 'podcast'],
    ),
    _CommandItem(
      title: 'My Library & Collections',
      subtitle: 'Bookmarks, reading lists, and collaborative research groups',
      icon: Icons.local_library_rounded,
      route: '/saved',
      keywords: ['library', 'bookmarks', 'saved', 'collections', 'collaborate'],
    ),
    _CommandItem(
      title: 'Downloads & Offline Storage',
      subtitle: 'Manage cached PDFs, storage breakdown, and flight packs',
      icon: Icons.storage_rounded,
      route: '/storage',
      keywords: ['storage', 'offline', 'downloads', 'pdf', 'flight'],
    ),
    _CommandItem(
      title: 'Paper Comparison Matrix',
      subtitle: 'Synthesize methodology, consensus, and divergence across papers',
      icon: Icons.compare_arrows_rounded,
      route: '/compare',
      keywords: ['compare', 'matrix', 'comparison', 'tray', 'synthesize'],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _inputController.addListener(_onQueryChanged);
  }

  @override
  void dispose() {
    _inputController.removeListener(_onQueryChanged);
    _inputController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onQueryChanged() {
    setState(() {});
  }

  void _executeSearch(String query) {
    final q = query.trim();
    if (q.isEmpty) return;
    Navigator.of(context, rootNavigator: true).pop();
    context.push('/search?q=${Uri.encodeComponent(q)}');
  }

  void _navigateToRoute(String route) {
    Navigator.of(context, rootNavigator: true).pop();
    context.push(route);
  }

  @override
  Widget build(BuildContext context) {
    final query = _inputController.text.trim();
    final recentSearches = UserPreferences.instance.searchHistory;

    final filteredDestinations = _destinations
        .where((d) => d.matches(query))
        .toList();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 580, maxHeight: 520),
        child: Material(
          color: context.athenaColors.surfaceBase,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          elevation: 24,
          shadowColor: Colors.black.withValues(alpha: 0.5),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: context.athenaColors.borderSubtle,
                width: 1.2,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Top Search Bar
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: context.athenaColors.surfaceSunken,
                    border: Border(
                      bottom: BorderSide(
                        color: context.athenaColors.borderSubtle,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.search_rounded, size: 22, color: context.athenaColors.accent),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _inputController,
                          focusNode: _focusNode,
                          autofocus: true,
                          textInputAction: TextInputAction.search,
                          onSubmitted: _executeSearch,
                          decoration: InputDecoration(
                            hintText: 'Type a command, destination, or research query...',
                            hintStyle: context.athenaType.body.copyWith(color: context.athenaColors.textMuted),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                          style: context.athenaType.body.copyWith(fontWeight: FontWeight.w600, color: context.athenaColors.textPrimary),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                        decoration: BoxDecoration(
                          color: context.athenaColors.borderSubtle,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'ESC',
                          style: context.athenaType.caption.copyWith(fontWeight: FontWeight.w700, color: context.athenaColors.textSecondary),
                        ),
                      ),
                    ],
                  ),
                ),

                // Content List
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    children: [
                      // Direct Search Action when query is entered
                      if (query.isNotEmpty) ...[
                        ListTile(
                          dense: true,
                          leading: Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: context.athenaColors.accent.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(Icons.auto_awesome, size: 16, color: context.athenaColors.accent),
                          ),
                          title: Text(
                            'Search literature for "$query"',
                            style: context.athenaType.bodySm.copyWith(fontWeight: FontWeight.w700, color: context.athenaColors.textPrimary),
                          ),
                          subtitle: Text(
                            'Run hybrid semantic and live federated search',
                            style: context.athenaType.caption.copyWith(color: context.athenaColors.textSecondary),
                          ),
                          trailing: const Icon(Icons.keyboard_return_rounded, size: 16),
                          onTap: () => _executeSearch(query),
                        ),
                        const Divider(height: 12),
                      ],

                      // Recent Searches Section (shown first when query is empty)
                      if (query.isEmpty && recentSearches.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                          child: Text(
                            'RECENT RESEARCH QUERIES',
                            style: context.athenaType.caption.copyWith(fontWeight: FontWeight.w800, color: context.athenaColors.textSecondary),
                          ),
                        ),
                        for (final q in recentSearches.take(4))
                          ListTile(
                            dense: true,
                            leading: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: context.athenaColors.surfaceSunken,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.history_rounded, size: 16, color: AthenaPalette.gray400),
                            ),
                            title: Text(
                              q,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.athenaType.bodySm.copyWith(fontWeight: FontWeight.w600, color: context.athenaColors.textPrimary),
                            ),
                            trailing: const Icon(Icons.north_west_rounded, size: 13, color: AthenaPalette.gray400),
                            onTap: () => _executeSearch(q),
                          ),
                        const Divider(height: 16),
                      ],

                      // Destinations Section
                      if (filteredDestinations.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                          child: Text(
                            'Destinations & workspaces',
                            style: context.athenaType.caption.copyWith(fontWeight: FontWeight.w800, color: context.athenaColors.textSecondary),
                          ),
                        ),
                        for (final item in filteredDestinations)
                          ListTile(
                            dense: true,
                            leading: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: context.athenaColors.surfaceSunken,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                item.icon,
                                size: 16,
                                color: context.athenaColors.textSecondary,
                              ),
                            ),
                            title: Text(
                              item.title,
                              style: context.athenaType.bodySm.copyWith(fontWeight: FontWeight.w700, color: context.athenaColors.textPrimary),
                            ),
                            subtitle: Text(
                              item.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.athenaType.caption.copyWith(color: context.athenaColors.textSecondary),
                            ),
                            trailing: Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 12,
                              color: context.athenaColors.textMuted,
                            ),
                            onTap: () => _navigateToRoute(item.route),
                          ),
                      ],
                    ],
                  ),
                ),

                // Footer Keyboard Hints
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                  decoration: BoxDecoration(
                    color: context.athenaColors.surfaceSunken,
                    border: Border(
                      top: BorderSide(
                        color: context.athenaColors.borderSubtle,
                      ),
                    ),
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildKeyHint('⌘K', 'Open Palette'),
                        const SizedBox(width: 14),
                        _buildKeyHint('↵', 'Execute'),
                        const SizedBox(width: 14),
                        _buildKeyHint('ESC', 'Dismiss'),
                        const SizedBox(width: 20),
                        Text(
                          'Athena Command Palette',
                          style: context.athenaType.caption.copyWith(fontWeight: FontWeight.w600, color: context.athenaColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKeyHint(String keyLabel, String actionLabel) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
          decoration: BoxDecoration(
            color: context.athenaColors.surfaceBase,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: context.athenaColors.borderStrong,
            ),
          ),
          child: Text(
            keyLabel,
            style: context.athenaType.caption.copyWith(fontWeight: FontWeight.w800, color: context.athenaColors.textSecondary),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          actionLabel,
          style: context.athenaType.caption.copyWith(color: context.athenaColors.textSecondary),
        ),
      ],
    );
  }
}
