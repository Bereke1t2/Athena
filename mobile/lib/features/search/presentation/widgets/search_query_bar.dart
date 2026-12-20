import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import 'search_filter_button.dart';

class SearchQueryBar extends StatelessWidget {
  const SearchQueryBar({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.onSubmitted,
    required this.onChanged,
    required this.onClear,
    required this.activeFilterCount,
    required this.onFilters,
    required this.isLive,
    required this.onModeChanged,
    required this.showControls,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onSubmitted;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final int activeFilterCount;
  final VoidCallback onFilters;
  final bool isLive;
  final ValueChanged<bool> onModeChanged;
  final bool showControls;

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    final t = context.athenaType;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AthenaSpace.lg, AthenaSpace.xs, AthenaSpace.lg, AthenaSpace.md),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: SearchBar(
                  controller: controller,
                  focusNode: focusNode,
                  hintText: 'Search papers, DOIs, arXiv IDs, authors…',
                  textInputAction: TextInputAction.search,
                  onSubmitted: onSubmitted,
                  onChanged: onChanged,
                  elevation: const WidgetStatePropertyAll(0),
                  backgroundColor: WidgetStatePropertyAll(c.surfaceBase),
                  side:
                      WidgetStatePropertyAll(BorderSide(color: c.borderSubtle)),
                  shape: WidgetStatePropertyAll(RoundedRectangleBorder(
                      borderRadius: AthenaRadius.pillAll)),
                  textStyle: WidgetStatePropertyAll(t.body),
                  hintStyle: WidgetStatePropertyAll(
                      t.body.copyWith(color: c.textMuted)),
                  leading: Icon(Icons.search_rounded, color: c.textSecondary),
                  trailing: [
                    if (controller.text.isNotEmpty)
                      IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        tooltip: 'Clear',
                        onPressed: onClear,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AthenaSpace.sm),
              SearchFilterButton(
                  activeCount: activeFilterCount, onPressed: onFilters),
            ],
          ),
          if (showControls) ...[
            const SizedBox(height: AthenaSpace.md),
            AthenaSegmented<bool>(
              options: const {false: 'Corpus', true: 'Live Web'},
              value: isLive,
              onChanged: onModeChanged,
            ),
          ],
        ],
      ),
    );
  }
}
