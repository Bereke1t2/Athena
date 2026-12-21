import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/prefs/prefs_providers.dart';
import '../../../core/widgets/athena_top_bar.dart';
import '../../../core/widgets/ui/ui.dart';
import '../domain/search.dart';
import 'search_notifier.dart';
import 'widgets/search_filters_sheet.dart';
import 'widgets/search_idle_view.dart';
import 'widgets/search_query_bar.dart';
import 'widgets/search_results_view.dart';
import 'widgets/search_suggestions_view.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key, this.initialQuery});

  final String? initialQuery;

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocusChange);
    if (widget.initialQuery != null && widget.initialQuery!.trim().isNotEmpty) {
      _controller.text = widget.initialQuery!.trim();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref
            .read(searchNotifierProvider.notifier)
            .submit(widget.initialQuery!.trim());
      });
    }
  }

  void _onFocusChange() {
    setState(() {});
  }

  @override
  void didUpdateWidget(SearchScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialQuery != null &&
        widget.initialQuery!.trim().isNotEmpty &&
        widget.initialQuery != oldWidget.initialQuery) {
      _controller.text = widget.initialQuery!.trim();
      ref
          .read(searchNotifierProvider.notifier)
          .submit(widget.initialQuery!.trim());
    }
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocusChange);
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  bool get _shouldShowSuggestions {
    final query = _controller.text.trim();
    if (query.length < 2) return false;
    final state = ref.read(searchNotifierProvider);
    if (!state.submitted) return true;
    return _focus.hasFocus &&
        query.toLowerCase() != state.filters.query.toLowerCase();
  }

  int _activeFilterCount(SearchFilters f) {
    int count = 0;
    if (f.mode != SearchMode.hybrid) count++;
    if (f.openAccess == true) count++;
    if (f.minCitations != null && f.minCitations! > 0) count++;
    if (f.publishedAfter != null) count++;
    if (f.sort != SearchSort.relevance) count++;
    return count;
  }

  void _showFiltersSheet(BuildContext context, SearchFilters current) {
    showAthenaSheet<void>(
      context: context,
      title: 'Search filters',
      builder: (_) => SearchFiltersSheet(
        currentFilters: current,
        onApply: (updated) {
          ref.read(searchNotifierProvider.notifier).applyAdvancedFilters(
                mode: updated.mode,
                sort: updated.sort,
                openAccess: updated.openAccess,
                minCitations: updated.minCitations,
                publishedAfter: updated.publishedAfter,
                publishedBefore: updated.publishedBefore,
                source: updated.source,
                clearDates: updated.publishedAfter == null,
                clearMinCitations: updated.minCitations == null,
              );
        },
      ),
    );
  }

  void _runQuery(String q) {
    _controller.text = q;
    _focus.unfocus();
    ref.read(searchNotifierProvider.notifier).submit(q);
  }

  Widget _body(SearchState state) {
    final notifier = ref.read(searchNotifierProvider.notifier);
    if (_shouldShowSuggestions) {
      final query = _controller.text.trim();
      return SearchSuggestionsView(
        query: query,
        onSearch: () => _runQuery(query),
        onTopic: (topic) => _runQuery(topic.name),
      );
    }
    if (!state.submitted) {
      return SearchIdleView(
        history: ref.watch(searchHistoryProvider),
        onQuery: _runQuery,
        onRemoveHistory: (q) =>
            ref.read(searchHistoryProvider.notifier).remove(q),
        onClearHistory: () => ref.read(searchHistoryProvider.notifier).clear(),
      );
    }
    return SearchResultsView(
      state: state,
      onSearchWeb: () => notifier.setLiveSearch(true),
      onRetry: () => notifier.submit(_controller.text),
      onLoadMore: notifier.loadMore,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(searchNotifierProvider);
    final notifier = ref.read(searchNotifierProvider.notifier);

    return AthenaScaffold(
      appBar: const AthenaTopBar(title: 'Search', showLeading: false),
      body: Column(
        children: [
          SearchQueryBar(
            controller: _controller,
            focusNode: _focus,
            onSubmitted: (q) {
              _focus.unfocus();
              notifier.submit(q);
            },
            onChanged: (_) => setState(() {}),
            onClear: () {
              _controller.clear();
              notifier.reset();
              setState(() {});
              _focus.requestFocus();
            },
            activeFilterCount: _activeFilterCount(state.filters),
            onFilters: () => _showFiltersSheet(context, state.filters),
            isLive: state.filters.isLive,
            onModeChanged: notifier.setLiveSearch,
            showControls: state.submitted && !_shouldShowSuggestions,
          ),
          Expanded(child: _body(state)),
        ],
      ),
    );
  }
}
