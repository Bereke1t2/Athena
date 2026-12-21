import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/annotation.dart';
import '../annotations_notifier.dart';
import 'highlight_card.dart';

/// Centralized view for browsing, filtering, and exporting text highlights and notes across papers.
class HighlightsTabView extends ConsumerStatefulWidget {
  const HighlightsTabView({super.key});

  @override
  ConsumerState<HighlightsTabView> createState() => _HighlightsTabViewState();
}

class _HighlightsTabViewState extends ConsumerState<HighlightsTabView> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _exportAllToMarkdown(List<UserAnnotation> items) {
    if (items.isEmpty) return;

    final buffer = StringBuffer('# Athena Research Highlights\n\n');
    buffer.writeln(
        'Exported ${items.length} annotations on ${DateTime.now().toLocal().toString().split('.').first}\n');

    for (final item in items) {
      buffer.writeln('### ${item.paperTitle}');
      final meta = [
        if (item.paperVenue.isNotEmpty) item.paperVenue,
        if (item.paperYear != null) '${item.paperYear}',
        'Page ${item.pageNumber}',
      ].join(' · ');
      if (meta.isNotEmpty) buffer.writeln('*$meta*\n');
      buffer.writeln('> ${item.selectedText}\n');
      if (item.note.isNotEmpty) {
        buffer.writeln('**Note**: ${item.note}\n');
      }
      buffer.writeln('---\n');
    }

    Clipboard.setData(ClipboardData(text: buffer.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Exported highlights copied to clipboard as Markdown'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    final c = context.athenaColors;
    final state = ref.watch(userAnnotationsProvider);
    final notifier = ref.read(userAnnotationsProvider.notifier);
    final filtered = state.searchQuery.isNotEmpty ||
        (state.selectedColor != null && state.selectedColor!.isNotEmpty);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
              AthenaSpace.lg, AthenaSpace.md, AthenaSpace.lg, AthenaSpace.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search highlights & margin notes...',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            notifier.setSearchQuery('');
                          },
                        )
                      : null,
                ),
                onSubmitted: (val) => notifier.setSearchQuery(val.trim()),
              ),
              const SizedBox(height: AthenaSpace.md),
              Row(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          AthenaChip(
                            label: 'All',
                            selected: state.selectedColor == null ||
                                state.selectedColor!.isEmpty,
                            onTap: () => notifier.setColorFilter(null),
                          ),
                          for (final col in AnnotationColor.values) ...[
                            const SizedBox(width: AthenaSpace.sm),
                            FilterChip(
                              avatar: CircleAvatar(
                                  radius: 6,
                                  backgroundColor: Color(col.colorHex)),
                              label: Text(col.label),
                              selected: state.selectedColor == col.code,
                              selectedColor: Color(col.tintHex),
                              showCheckmark: false,
                              side: BorderSide(color: c.borderSubtle),
                              shape: const StadiumBorder(),
                              onSelected: (_) =>
                                  notifier.setColorFilter(col.code),
                              labelStyle: t.label.copyWith(
                                color: state.selectedColor == col.code
                                    ? c.textPrimary
                                    : c.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (state.items.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.file_download_outlined, size: 20),
                      tooltip: 'Export Markdown',
                      onPressed: () => _exportAllToMarkdown(state.items),
                    ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => notifier.refresh(),
            child: state.isLoading && state.items.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : state.items.isEmpty
                    ? LayoutBuilder(
                        builder: (context, constraints) =>
                            SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          child: SizedBox(
                            height: constraints.maxHeight,
                            child: EmptyView(
                              icon: Icons.edit_note_rounded,
                              title: filtered
                                  ? 'No matching highlights'
                                  : 'No highlights saved yet',
                              subtitle: filtered
                                  ? 'Try clearing your color filter or adjusting your search keywords.'
                                  : 'Select text while reading papers to highlight key passages and add margin notes.',
                            ),
                          ),
                        ),
                      )
                    : ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.symmetric(
                            horizontal: AthenaSpace.lg,
                            vertical: AthenaSpace.xs),
                        itemCount: state.items.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AthenaSpace.md),
                        itemBuilder: (context, i) {
                          final item = state.items[i];
                          return HighlightCard(
                            item: item,
                            onDelete: () => notifier.deleteAnnotation(
                                item.id, item.paperId),
                          );
                        },
                      ),
          ),
        ),
      ],
    );
  }
}
