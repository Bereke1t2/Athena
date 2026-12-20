import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ai_formatted_text.dart';
import '../../../../core/widgets/athena_branding.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/ai_models.dart';

class ChatMessageBubble extends StatelessWidget {
  const ChatMessageBubble(
      {super.key, required this.message, this.streaming = false});

  final ChatMessage message;
  final bool streaming;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return message.isUser
        ? _UserBubble(text: message.content, maxWidth: width * 0.84)
        : _AssistantMessage(
            message: message, streaming: streaming, maxWidth: width * 0.92);
  }
}

class _UserBubble extends StatelessWidget {
  const _UserBubble({required this.text, required this.maxWidth});

  final String text;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    final t = context.athenaType;
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: AthenaSpace.sm),
        padding: const EdgeInsets.symmetric(
            horizontal: AthenaSpace.lg, vertical: AthenaSpace.md),
        constraints: BoxConstraints(maxWidth: maxWidth),
        decoration: BoxDecoration(
          color: c.surfaceSunken,
          border: Border.all(color: c.borderSubtle),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(AthenaRadius.lg),
            topRight: Radius.circular(AthenaRadius.lg),
            bottomLeft: Radius.circular(AthenaRadius.lg),
            bottomRight: Radius.circular(AthenaSpace.xs),
          ),
        ),
        child: Text(text, style: t.body),
      ),
    );
  }
}

class _AssistantMessage extends StatelessWidget {
  const _AssistantMessage({
    required this.message,
    required this.streaming,
    required this.maxWidth,
  });

  final ChatMessage message;
  final bool streaming;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    final t = context.athenaType;
    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AthenaSpace.sm),
          child: AthenaCard(
            padding: const EdgeInsets.all(AthenaSpace.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const AthenaArcEmblem(size: 16),
                    const SizedBox(width: AthenaSpace.sm),
                    Text('Athena', style: t.label),
                    const SizedBox(width: AthenaSpace.sm),
                    const AthenaBadge(
                        label: 'Grounded', tone: AthenaBadgeTone.openAccess),
                  ],
                ),
                const SizedBox(height: AthenaSpace.md),
                AiFormattedText(
                  text: message.content,
                  streaming: streaming,
                  baseStyle: t.body.copyWith(color: c.textPrimary),
                ),
                if (message.citations.isNotEmpty) ...[
                  const SizedBox(height: AthenaSpace.md),
                  Wrap(
                    spacing: AthenaSpace.sm,
                    runSpacing: AthenaSpace.sm,
                    children: [
                      for (var i = 0; i < message.citations.length; i++)
                        CitationChip(
                            index: i + 1, citation: message.citations[i]),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CitationChip extends StatelessWidget {
  const CitationChip({super.key, required this.index, required this.citation});

  final int index;
  final ChatCitation citation;

  @override
  Widget build(BuildContext context) {
    final label =
        citation.sectionPath.isNotEmpty ? citation.sectionPath : 'source';
    return Tooltip(
      message: citation.quote,
      child: InkWell(
        borderRadius: AthenaRadius.pillAll,
        onTap: () => showCitationSource(context, citation),
        child: AthenaBadge(label: '$index  $label'),
      ),
    );
  }
}

Future<void> showCitationSource(BuildContext context, ChatCitation citation) {
  return showAthenaSheet<void>(
    context: context,
    title: 'Source excerpt',
    builder: (ctx) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (citation.sectionPath.isNotEmpty) ...[
          Text(citation.sectionPath,
              style: ctx.athenaType.label
                  .copyWith(color: ctx.athenaColors.accent)),
          const SizedBox(height: AthenaSpace.md),
        ],
        SelectableText(citation.quote, style: ctx.athenaType.bodySm),
      ],
    ),
  );
}
