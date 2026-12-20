import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/search.dart';

class SearchFiltersSheet extends StatefulWidget {
  const SearchFiltersSheet({
    super.key,
    required this.currentFilters,
    required this.onApply,
  });

  final SearchFilters currentFilters;
  final ValueChanged<SearchFilters> onApply;

  @override
  State<SearchFiltersSheet> createState() => _SearchFiltersSheetState();
}

class _SearchFiltersSheetState extends State<SearchFiltersSheet> {
  late SearchMode _mode;
  late SearchSort _sort;
  late bool? _openAccess;
  late int? _minCitations;
  late DateTime? _publishedAfter;
  late String? _source;

  @override
  void initState() {
    super.initState();
    _mode = widget.currentFilters.mode;
    _sort = widget.currentFilters.sort;
    _openAccess = widget.currentFilters.openAccess;
    _minCitations = widget.currentFilters.minCitations;
    _publishedAfter = widget.currentFilters.publishedAfter;
    _source = widget.currentFilters.source;
  }

  void _reset() {
    setState(() {
      _mode = SearchMode.hybrid;
      _sort = SearchSort.relevance;
      _openAccess = null;
      _minCitations = null;
      _publishedAfter = null;
      _source = null;
    });
  }

  Widget _chips<T>({
    required List<(String, T)> options,
    required bool Function(T) isSelected,
    required ValueChanged<T> onSelect,
  }) {
    return Wrap(
      spacing: AthenaSpace.sm,
      runSpacing: AthenaSpace.sm,
      children: [
        for (final (label, value) in options)
          AthenaChip(
            label: label,
            selected: isSelected(value),
            onTap: () => setState(() => onSelect(value)),
          ),
      ],
    );
  }

  bool _sameMonth(DateTime? a, DateTime? b) =>
      (a == null && b == null) ||
      (a != null && b != null && a.year == b.year && a.month == b.month);

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    final t = context.athenaType;
    final now = DateTime.now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Search mode'),
        _chips<SearchMode>(
          options: [for (final m in SearchMode.values) (m.label, m)],
          isSelected: (m) => _mode == m,
          onSelect: (m) => _mode = m,
        ),
        const SizedBox(height: AthenaSpace.xl),
        const SectionHeader(title: 'Sort order'),
        _chips<SearchSort>(
          options: const [
            ('Relevance', SearchSort.relevance),
            ('Newest First', SearchSort.newest),
            ('Most Cited', SearchSort.citations),
          ],
          isSelected: (s) => _sort == s,
          onSelect: (s) => _sort = s,
        ),
        const SizedBox(height: AthenaSpace.xl),
        const SectionHeader(title: 'Minimum citations'),
        _chips<int?>(
          options: const [
            ('Any', null),
            ('10+', 10),
            ('50+', 50),
            ('100+', 100),
            ('500+', 500),
          ],
          isSelected: (n) => _minCitations == n,
          onSelect: (n) => _minCitations = n,
        ),
        const SizedBox(height: AthenaSpace.xl),
        const SectionHeader(title: 'Published within'),
        _chips<DateTime?>(
          options: [
            ('Any time', null),
            ('Past year', now.subtract(const Duration(days: 365))),
            ('Past 3 years', now.subtract(const Duration(days: 365 * 3))),
            ('Past 5 years', now.subtract(const Duration(days: 365 * 5))),
          ],
          isSelected: (d) => _sameMonth(_publishedAfter, d),
          onSelect: (d) => _publishedAfter = d,
        ),
        const SizedBox(height: AthenaSpace.xl),
        AthenaCard(
          radius: AthenaRadius.md,
          padding: const EdgeInsets.symmetric(
              horizontal: AthenaSpace.md, vertical: AthenaSpace.xs),
          child: Row(
            children: [
              Icon(Icons.lock_open_rounded,
                  size: 20, color: c.openAccessEmerald),
              const SizedBox(width: AthenaSpace.md),
              Expanded(child: Text('Open Access Only', style: t.label)),
              Switch.adaptive(
                value: _openAccess == true,
                activeTrackColor: c.accent,
                onChanged: (val) =>
                    setState(() => _openAccess = val ? true : null),
              ),
            ],
          ),
        ),
        const SizedBox(height: AthenaSpace.xl),
        Row(
          children: [
            AthenaButton(
              label: 'Reset',
              variant: AthenaButtonVariant.secondary,
              onPressed: _reset,
            ),
            const SizedBox(width: AthenaSpace.md),
            Expanded(
              child: AthenaButton(
                label: 'Apply Filters',
                expand: true,
                onPressed: () {
                  widget.onApply(widget.currentFilters.copyWith(
                    mode: _mode,
                    sort: _sort,
                    openAccess: _openAccess,
                    minCitations: _minCitations,
                    publishedAfter: _publishedAfter,
                    source: _source,
                    clearDates: _publishedAfter == null,
                    clearMinCitations: _minCitations == null,
                  ));
                  Navigator.of(context).pop();
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}
