import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../topics/domain/topic.dart';
import '../topic_suggestions_provider.dart';

class SearchSuggestionsView extends ConsumerWidget {
  const SearchSuggestionsView({
    super.key,
    required this.query,
    required this.onSearch,
    required this.onTopic,
  });

  final String query;
  final VoidCallback onSearch;
  final ValueChanged<Topic> onTopic;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.athenaColors;
    final t = context.athenaType;
    final suggestions = ref.watch(topicSuggestionsProvider(query));
    return ListView(
      padding: const EdgeInsets.symmetric(
          horizontal: AthenaSpace.lg, vertical: AthenaSpace.sm),
      children: [
        AthenaListTile(
          title: 'Search for "$query"',
          subtitle: 'Search corpus and federated web repositories',
          leading: Icon(Icons.search_rounded, color: c.accent),
          trailing:
              Icon(Icons.arrow_forward_rounded, size: 18, color: c.textMuted),
          onTap: onSearch,
        ),
        suggestions.when(
          data: (topics) => topics.isEmpty
              ? const SizedBox.shrink()
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: AthenaSpace.md),
                    const SectionHeader(title: 'TOPIC & FIELD SUGGESTIONS'),
                    for (final topic in topics)
                      AthenaListTile(
                        title: topic.name,
                        subtitle: topic.parentName != null &&
                                topic.parentName!.isNotEmpty
                            ? topic.parentName!
                            : (topic.isField
                                ? 'Academic Field'
                                : 'Research Area'),
                        leading: Icon(
                          topic.isField
                              ? Icons.account_balance_rounded
                              : Icons.tag_rounded,
                          size: 20,
                          color: c.textSecondary,
                        ),
                        trailing: topic.paperCountEstimate > 0
                            ? AthenaBadge(
                                label: '${topic.paperCountEstimate} papers')
                            : null,
                        onTap: () => onTopic(topic),
                      ),
                  ],
                ),
          loading: () => Padding(
            padding: const EdgeInsets.symmetric(vertical: AthenaSpace.md),
            child: Row(
              children: [
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: AthenaSpace.md),
                Text('Finding matching research topics…', style: t.bodySm),
              ],
            ),
          ),
          error: (_, __) => const SizedBox.shrink(),
        ),
      ],
    );
  }
}
