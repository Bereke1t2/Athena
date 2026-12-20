import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/prefs/saved_papers.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../feed/domain/feed.dart';
import '../../../feed/presentation/feed_notifier.dart';

class _PaperOption {
  const _PaperOption({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.isSaved,
  });

  final String id;
  final String title;
  final String subtitle;
  final bool isSaved;
}

class PaperSelectorSheet extends ConsumerStatefulWidget {
  const PaperSelectorSheet({
    super.key,
    required this.currentActiveId,
    required this.onSelect,
  });

  final String currentActiveId;
  final void Function(String id, String title) onSelect;

  @override
  ConsumerState<PaperSelectorSheet> createState() => _PaperSelectorSheetState();
}

class _PaperSelectorSheetState extends ConsumerState<PaperSelectorSheet> {
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<_PaperOption> _options() {
    final saved = ref.watch(savedPapersProvider);
    final feedItems = ref
            .watch(feedNotifierProvider(FeedSection.latest))
            .valueOrNull
            ?.items ??
        [];
    final options = <_PaperOption>[];
    final seen = <String>{};
    for (final s in saved) {
      if (!seen.add(s.id)) continue;
      final sub = s.venue.isNotEmpty
          ? '${s.venue} • ${s.year > 0 ? s.year : "Saved"}'
          : (s.year > 0 ? '${s.year} • Saved Paper' : 'Saved Paper');
      options.add(
          _PaperOption(id: s.id, title: s.title, subtitle: sub, isSaved: true));
    }
    for (final f in feedItems) {
      if (!seen.add(f.paper.id)) continue;
      final year = f.paper.year > 0 ? '${f.paper.year}' : '';
      final venue =
          f.paper.venueName.isNotEmpty ? f.paper.venueName : 'Feed Discovery';
      options.add(_PaperOption(
        id: f.paper.id,
        title: f.paper.title,
        subtitle: year.isNotEmpty ? '$venue • $year' : venue,
        isSaved: false,
      ));
    }
    return options;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    final t = context.athenaType;
    final options = _options();
    final query = _search.text.trim().toLowerCase();
    final filtered = query.isEmpty
        ? options
        : options
            .where((o) =>
                o.title.toLowerCase().contains(query) ||
                o.subtitle.toLowerCase().contains(query))
            .toList();

    return ConstrainedBox(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.65),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Select a paper for grounded analysis', style: t.bodySm),
          const SizedBox(height: AthenaSpace.md),
          TextField(
            controller: _search,
            style: t.body,
            decoration: InputDecoration(
              hintText: 'Filter saved and recent papers...',
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: _search.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded, size: 18),
                      onPressed: _search.clear,
                    )
                  : null,
              isDense: true,
            ),
          ),
          const SizedBox(height: AthenaSpace.md),
          if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AthenaSpace.xxl),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.article_outlined, size: 32, color: c.textMuted),
                    const SizedBox(height: AthenaSpace.sm),
                    Text(
                      query.isNotEmpty
                          ? 'No matching papers found'
                          : 'No papers found in library or feed yet',
                      style: t.bodySm,
                    ),
                  ],
                ),
              ),
            )
          else
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: filtered.length,
                itemBuilder: (ctx, i) {
                  final opt = filtered[i];
                  final isCurrent = opt.id == widget.currentActiveId;
                  return AthenaListTile(
                    title: opt.title,
                    subtitle: opt.subtitle,
                    leading: Icon(
                      opt.isSaved
                          ? Icons.bookmark_rounded
                          : Icons.article_outlined,
                      size: 20,
                      color: opt.isSaved ? c.accent : c.textSecondary,
                    ),
                    trailing: isCurrent
                        ? const AthenaBadge(
                            label: 'Active',
                            icon: Icons.check_rounded,
                            tone: AthenaBadgeTone.openAccess)
                        : Icon(Icons.chevron_right_rounded,
                            size: 20, color: c.textMuted),
                    onTap: () => widget.onSelect(opt.id, opt.title),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
