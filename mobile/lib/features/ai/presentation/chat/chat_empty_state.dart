import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/suggested_prompt_card.dart';
import '../../../../core/widgets/ui/ui.dart';

class ChatEmptyState extends StatelessWidget {
  const ChatEmptyState({
    super.key,
    required this.isCollection,
    required this.targetTitle,
    required this.onPrompt,
  });

  final bool isCollection;
  final String targetTitle;
  final ValueChanged<String> onPrompt;

  static String greeting(DateTime now) {
    final part = now.hour < 12
        ? 'Good Morning'
        : now.hour < 17
            ? 'Good Afternoon'
            : 'Good Evening';
    return '$part, Scholar.';
  }

  static const _collectionPrompts = [
    'Compare the core methodologies across these papers',
    'What are the conflicting findings or open debates?',
    'Summarize the key breakthroughs in this collection',
    'Which paper is most relevant for practical deployment?',
  ];

  static const _paperPrompts = [
    'What is the core breakthrough?',
    'Explain the methodology simply',
    'What are the key limitations?',
    'Compare findings with consensus',
  ];

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    final title = targetTitle.isNotEmpty
        ? targetTitle
        : 'Exploring the Use of Technology in Elementary School Classrooms';
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
          AthenaSpace.xl, AthenaSpace.xl, AthenaSpace.xl, AthenaSpace.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(greeting(DateTime.now()), style: t.headline),
          const SizedBox(height: AthenaSpace.xs),
          Text('What are we exploring today?',
              style: t.title.copyWith(color: t.muted)),
          const SizedBox(height: AthenaSpace.xl),
          SuggestedPromptCard(
            actionLead: isCollection
                ? 'Synthesize insights across'
                : 'Summarize the methodology',
            targetTitle: title,
            onTap: () => onPrompt(isCollection
                ? 'Synthesize the core breakthroughs and shared themes across the papers in "$title"'
                : 'Summarize the methodology used in the paper "$title"'),
          ),
          const SizedBox(height: AthenaSpace.xl),
          const SectionHeader(title: 'Explore scholarly inquiries'),
          Wrap(
            spacing: AthenaSpace.sm,
            runSpacing: AthenaSpace.sm,
            children: [
              for (final q in isCollection ? _collectionPrompts : _paperPrompts)
                AthenaChip(label: q, onTap: () => onPrompt(q)),
            ],
          ),
        ],
      ),
    );
  }
}
