import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/athena_top_bar.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/ui/ui.dart';
import '../../auth/presentation/auth_notifier.dart';
import '../domain/digest_models.dart';
import 'digest_notifier.dart';
import 'widgets/digest_guest_banner.dart';
import 'widgets/digest_podcast_card.dart';
import 'widgets/digest_pulse_strip.dart';
import 'widgets/digest_sections.dart';
import 'widgets/digest_synthesis_card.dart';
import 'widgets/digest_takeaways.dart';

class DigestScreen extends ConsumerWidget {
  const DigestScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(digestNotifierProvider);
    final notifier = ref.read(digestNotifierProvider.notifier);
    final authState = ref.watch(authNotifierProvider);

    return AthenaScaffold(
      appBar: AthenaTopBar(
        title: 'Research Digest',
        showLeading: false,
        actions: [
          if (state.digest != null)
            AthenaCircularIconButton(
              icon: Icons.copy_all_rounded,
              tooltip: 'Copy Briefing',
              onPressed: () async {
                final md = formatDigestMarkdown(state.digest!);
                await Clipboard.setData(ClipboardData(text: md));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                          'Research briefing copied to clipboard as Markdown.'),
                      behavior: SnackBarBehavior.floating,
                      duration: Duration(seconds: 2),
                    ),
                  );
                }
              },
            ),
          AthenaCircularIconButton(
            icon: Icons.refresh_rounded,
            tooltip: 'Refresh Briefing',
            onPressed: state.isGenerating || state.isLoading
                ? null
                : () {
                    if (!authState.isAuthenticated) {
                      notifier.loadLatest();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                              'Updated latest research briefing for your topics.'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    } else {
                      notifier.regenerate();
                    }
                  },
          ),
        ],
      ),
      body: Builder(
        builder: (context) {
          if (state.isLoading && state.digest == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.error != null && state.digest == null) {
            return ErrorView(
                failure: state.error!, onRetry: () => notifier.loadLatest());
          }
          final digest = state.digest;
          if (digest == null) {
            return const EmptyView(
              icon: Icons.auto_stories_outlined,
              title: 'No digest generated yet',
              subtitle: 'Follow research topics to receive periodic briefings.',
            );
          }
          final t = context.athenaType;
          final totalPapers = digest.sections
              .fold<int>(0, (sum, sec) => sum + sec.papers.length);
          final date =
              '${digest.generatedAt.day}/${digest.generatedAt.month}/${digest.generatedAt.year}';

          return RefreshIndicator(
            onRefresh: () => notifier.loadLatest(),
            color: context.athenaColors.accent,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AthenaSpace.lg,
                AthenaSpace.md,
                AthenaSpace.lg,
                AthenaSpace.xxxl,
              ),
              children: [
                if (!authState.isAuthenticated) ...[
                  DigestGuestBanner(
                      followedCount: notifier.followedTopics.length),
                  const SizedBox(height: AthenaSpace.lg),
                ],
                Row(
                  children: [
                    AthenaBadge(
                        label: digest.frequency, tone: AthenaBadgeTone.neutral),
                    const SizedBox(width: AthenaSpace.sm),
                    Text(date, style: t.caption),
                  ],
                ),
                const SizedBox(height: AthenaSpace.md),
                Text('Weekly Research Briefing', style: t.headline),
                const SizedBox(height: AthenaSpace.sm),
                Text(
                  'Recent breakthroughs, empirical discoveries, and key methodologies published this week across your topics.',
                  style: t.bodySm,
                ),
                const SizedBox(height: AthenaSpace.xl),
                if (digest.aiSummary.isNotEmpty) ...[
                  DigestSynthesisCard(
                    summary: digest.aiSummary,
                    totalPapers: totalPapers,
                    topicSlugs: [
                      for (final p in digest.pulses.take(4)) p.topicSlug
                    ],
                  ),
                  const SizedBox(height: AthenaSpace.lg),
                ],
                const DigestPodcastCard(),
                const SizedBox(height: AthenaSpace.xl),
                if (digest.topTakeaways.isNotEmpty) ...[
                  DigestTakeaways(takeaways: digest.topTakeaways),
                  const SizedBox(height: AthenaSpace.xl),
                ],
                if (digest.pulses.isNotEmpty) ...[
                  DigestPulseStrip(pulses: digest.pulses),
                  const SizedBox(height: AthenaSpace.xl),
                ],
                for (final section in digest.sections)
                  DigestSectionBlock(section: section),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Formats a research digest as a clean, structured Markdown document for export/sharing.
String formatDigestMarkdown(UserDigest digest) {
  final buffer = StringBuffer();
  buffer.writeln('# Athena AI · Weekly Research Briefing');
  buffer.writeln(
      'Generated: ${digest.generatedAt.toLocal().toString().split(" ")[0]}');
  buffer.writeln();

  if (digest.aiSummary.isNotEmpty) {
    buffer.writeln('## Executive AI Synthesis');
    buffer.writeln(digest.aiSummary);
    buffer.writeln();
  }

  if (digest.topTakeaways.isNotEmpty) {
    buffer.writeln('## Key Empirical Takeaways');
    for (final takeaway in digest.topTakeaways) {
      buffer.writeln('- $takeaway');
    }
    buffer.writeln();
  }

  if (digest.pulses.isNotEmpty) {
    buffer.writeln('## Topic Momentum');
    for (final p in digest.pulses) {
      final themes =
          p.keyThemes.isNotEmpty ? ' (${p.keyThemes.join(", ")})' : '';
      buffer.writeln(
          '- **${p.topicName}**: ${p.paperCount} recent papers$themes');
    }
    buffer.writeln();
  }

  if (digest.sections.isNotEmpty) {
    buffer.writeln('## Featured Research');
    for (final sec in digest.sections) {
      buffer.writeln('### ${sec.title}');
      for (final paper in sec.papers) {
        final year = paper.year > 0 ? ' (${paper.year})' : '';
        final venue = paper.venueName.isNotEmpty ? ' — ${paper.venueName}' : '';
        buffer.writeln('- **${paper.title}**$year$venue');
      }
      buffer.writeln();
    }
  }

  buffer.writeln('---');
  buffer.writeln('*Curated with Athena AI · Research Intelligence Platform*');
  return buffer.toString().trim();
}
