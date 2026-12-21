import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ai_formatted_text.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/ui/ui.dart';
import '../domain/ai_models.dart';
import 'summary_notifier.dart';

/// AI summary block for the paper detail screen: level selector + structured
/// sections, with honest "based on abstract" degradation labeling.
class PaperSummaryCard extends ConsumerStatefulWidget {
  const PaperSummaryCard({super.key, required this.paperId});

  final String paperId;

  @override
  ConsumerState<PaperSummaryCard> createState() => _PaperSummaryCardState();
}

class _PaperSummaryCardState extends ConsumerState<PaperSummaryCard> {
  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    final t = context.athenaType;
    final state = ref.watch(summaryNotifierProvider(widget.paperId));
    final notifier = ref.read(summaryNotifierProvider(widget.paperId).notifier);
    final data = state.data;

    return AthenaCard(
      padding: const EdgeInsets.all(AthenaSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome, size: 16, color: c.aiViolet),
              const SizedBox(width: AthenaSpace.sm),
              Expanded(
                child: Text('AI research summary', overflow: TextOverflow.ellipsis, style: t.label),
              ),
              if (data is AsyncData<PaperSummaryAI> && data.value.cacheHit)
                const AthenaBadge(label: 'INSTANT', tone: AthenaBadgeTone.accent, icon: Icons.bolt_rounded),
            ],
          ),
          const SizedBox(height: AthenaSpace.md),
          if (data is AsyncData<PaperSummaryAI> || (data is AsyncLoading<PaperSummaryAI> && data.hasValue))
            Wrap(
              spacing: AthenaSpace.sm,
              runSpacing: AthenaSpace.sm,
              children: [
                for (final level in ExplanationLevel.values)
                  AthenaChip(
                    label: level.label,
                    selected: state.level == level,
                    onTap: () => notifier.load(level),
                  ),
              ],
            ),
          const SizedBox(height: AthenaSpace.sm),
          _body(context, state, notifier),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, SummaryState state, SummaryNotifier notifier) {
    final c = context.athenaColors;
    final t = context.athenaType;
    final data = state.data;

    if (data is AsyncError<PaperSummaryAI>) {
      return ErrorView(failure: data.error, onRetry: notifier.load);
    }

    if (data == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Generate a grounded, multi-level scientific summary with key findings, methodology, and limitations.',
            style: t.bodySm,
          ),
          const SizedBox(height: AthenaSpace.lg),
          AthenaButton(
            label: 'Generate AI Summary',
            icon: Icons.auto_awesome,
            size: AthenaButtonSize.sm,
            onPressed: () => notifier.load(),
          ),
        ],
      );
    }

    return data.when(
      skipLoadingOnReload: true,
      loading: () => Padding(
        padding: const EdgeInsets.symmetric(vertical: AthenaSpace.xl),
        child: Center(
          child: Column(
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2.2, color: c.accent),
              ),
              const SizedBox(height: AthenaSpace.md),
              Text('Synthesizing paper with AI…', style: t.caption),
            ],
          ),
        ),
      ),
      error: (e, _) => ErrorView(failure: e, onRetry: notifier.load),
      data: (summary) => _summary(context, summary),
    );
  }

  Widget _summary(BuildContext context, PaperSummaryAI s) {
    final c = context.athenaColors;
    final t = context.athenaType;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AthenaSpace.md),
          decoration: BoxDecoration(
            color: c.surfaceSunken,
            borderRadius: AthenaRadius.mdAll,
            border: Border.all(color: c.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('TL;DR', style: t.label),
                  Flexible(
                    child: Text(
                      'Grounded in ${s.grounding.basedOn.replaceAll('_', ' ')}',
                      style: t.caption,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AthenaSpace.sm),
              AiFormattedText(
                text: s.tldr.isNotEmpty ? s.tldr : 'No TL;DR available.',
                baseStyle: t.body.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        if (s.sections.simpleExplanation.isNotEmpty) ...[
          const SizedBox(height: AthenaSpace.lg),
          _SummarySection(title: 'In Simple Terms', body: s.sections.simpleExplanation),
        ],
        if (s.sections.keyFindings.isNotEmpty) ...[
          const SizedBox(height: AthenaSpace.lg),
          Text('Key findings', style: t.label),
          const SizedBox(height: AthenaSpace.sm),
          for (final f in s.sections.keyFindings) _BulletRow(text: f, dotColor: c.accent),
        ],
        if (s.sections.methodology.isNotEmpty) ...[
          const SizedBox(height: AthenaSpace.lg),
          _SummarySection(title: 'Methodology', body: s.sections.methodology),
        ],
        if (s.sections.results.isNotEmpty) ...[
          const SizedBox(height: AthenaSpace.lg),
          _SummarySection(title: 'Results', body: s.sections.results),
        ],
        if (s.sections.limitations.isNotEmpty) ...[
          const SizedBox(height: AthenaSpace.lg),
          Text('Limitations', style: t.label),
          const SizedBox(height: AthenaSpace.sm),
          for (final l in s.sections.limitations) _BulletRow(text: l, dotColor: c.textMuted),
        ],
        if (s.sections.whyItMatters.isNotEmpty) ...[
          const SizedBox(height: AthenaSpace.lg),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AthenaSpace.md),
            decoration: BoxDecoration(
              color: c.surfaceSunken,
              borderRadius: AthenaRadius.mdAll,
              border: Border.all(color: c.borderStrong),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Why it matters', style: t.label),
                const SizedBox(height: AthenaSpace.xs),
                AiFormattedText(text: s.sections.whyItMatters, baseStyle: t.body),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _BulletRow extends StatelessWidget {
  const _BulletRow({required this.text, required this.dotColor});

  final String text;
  final Color dotColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AthenaSpace.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Icon(Icons.circle, size: 5, color: dotColor),
          ),
          const SizedBox(width: AthenaSpace.sm),
          Expanded(child: AiFormattedText(text: text, baseStyle: context.athenaType.body)),
        ],
      ),
    );
  }
}

class _SummarySection extends StatelessWidget {
  const _SummarySection({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: t.label),
        const SizedBox(height: AthenaSpace.xs),
        AiFormattedText(text: body, baseStyle: t.body),
      ],
    );
  }
}
