import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../papers/presentation/audio_player_notifier.dart';
import '../digest_notifier.dart';

/// Weekly research podcast & continuous audio briefing card.
class DigestPodcastCard extends ConsumerStatefulWidget {
  const DigestPodcastCard({super.key});

  @override
  ConsumerState<DigestPodcastCard> createState() => _DigestPodcastCardState();
}

class _DigestPodcastCardState extends ConsumerState<DigestPodcastCard> {
  bool _isChaptersExpanded = false;
  String _selectedVoice = 'Alloy';

  static const List<String> _voices = [
    'Alloy',
    'Nova',
    'Echo',
    'Onyx',
    'Shimmer'
  ];

  static String _formatTimestamp(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _handlePlayAction(DigestState digestState) async {
    final audioPlayerNotifier = ref.read(audioPlayerProvider.notifier);
    final audioState = ref.read(audioPlayerProvider);

    final track = digestState.audioTrack;
    final isThisTrack = audioState.currentTrack != null &&
        track != null &&
        audioState.currentTrack!.id == track.id;

    if (isThisTrack) {
      audioPlayerNotifier.togglePlayPause();
      return;
    }

    if (track != null) {
      await audioPlayerNotifier.playTrack(track);
      return;
    }

    // Synthesize on-demand
    final synthesized = await ref
        .read(digestNotifierProvider.notifier)
        .synthesizeAudio(voice: _selectedVoice);
    if (synthesized != null && mounted) {
      await audioPlayerNotifier.playTrack(synthesized);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    final c = context.athenaColors;
    final digestState = ref.watch(digestNotifierProvider);
    final audioState = ref.watch(audioPlayerProvider);

    final track = digestState.audioTrack;
    final isThisTrack = audioState.currentTrack != null &&
        track != null &&
        audioState.currentTrack!.id == track.id;
    final isPlaying = isThisTrack && audioState.isPlaying;

    final chapters = track?.chapters ?? const [];
    final currentChapterIdx = isThisTrack ? audioState.currentChapterIndex : 1;

    return AthenaCard(
      padding: const EdgeInsets.all(AthenaSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.headphones_rounded, color: c.audioIndigo, size: 20),
              const SizedBox(width: AthenaSpace.sm),
              Expanded(
                  child: Text('ATHENA PODCAST · WEEKLY BRIEFING',
                      style: t.caption)),
              AthenaBadge(
                label: track != null
                    ? '${track.totalDuration.inMinutes} MIN EPISODE'
                    : '8 MIN EPISODE',
                icon: Icons.schedule_rounded,
              ),
            ],
          ),
          const SizedBox(height: AthenaSpace.md),
          Text('The Week in Science: Multidisciplinary Insights',
              style: t.titleSm),
          const SizedBox(height: AthenaSpace.xs),
          Text(
            'Listen to a continuous speech-ready audio synthesis covering breakthroughs across your topics, structured with chapter timestamps.',
            style: t.bodySm,
          ),
          const SizedBox(height: AthenaSpace.lg),
          Row(
            children: [
              Expanded(
                child: AthenaButton(
                  label: digestState.isSynthesizingAudio
                      ? 'Synthesizing Audio...'
                      : (isPlaying
                          ? 'Pause Briefing'
                          : (track != null
                              ? 'Listen to Briefing'
                              : 'Synthesize & Listen')),
                  icon: isPlaying
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  loading: digestState.isSynthesizingAudio,
                  expand: true,
                  onPressed: digestState.isSynthesizingAudio
                      ? null
                      : () => _handlePlayAction(digestState),
                ),
              ),
              const SizedBox(width: AthenaSpace.sm),
              PopupMenuButton<String>(
                tooltip: 'Select Voice',
                initialValue: _selectedVoice,
                onSelected: (v) => setState(() => _selectedVoice = v),
                itemBuilder: (ctx) => [
                  for (final v in _voices)
                    PopupMenuItem(
                      value: v,
                      child: Text(
                        v,
                        style: t.body.copyWith(
                          fontWeight: _selectedVoice == v
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                ],
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AthenaSpace.md, vertical: AthenaSpace.md),
                  decoration: BoxDecoration(
                    color: c.surfaceSunken,
                    borderRadius: AthenaRadius.mdAll,
                    border: Border.all(color: c.borderSubtle),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_selectedVoice, style: t.label),
                      Icon(Icons.arrow_drop_down,
                          size: 20, color: c.textSecondary),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AthenaSpace.sm),
              AthenaIconButton(
                icon: Icons.open_in_full_rounded,
                tooltip: 'Open Full Audio Studio',
                onPressed: () => context.push('/player'),
              ),
            ],
          ),
          if (chapters.isNotEmpty) ...[
            const SizedBox(height: AthenaSpace.md),
            InkWell(
              onTap: () =>
                  setState(() => _isChaptersExpanded = !_isChaptersExpanded),
              borderRadius: AthenaRadius.smAll,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AthenaSpace.sm),
                child: Row(
                  children: [
                    Expanded(
                        child: Text('${chapters.length} CHAPTERS · TIMELINE',
                            style: t.label)),
                    Icon(
                      _isChaptersExpanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      size: 20,
                      color: c.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
            if (_isChaptersExpanded)
              for (final ch in chapters)
                _ChapterRow(
                  timestamp: _formatTimestamp(ch.startOffset),
                  title: ch.title,
                  active: isThisTrack && currentChapterIdx == ch.index,
                  playing: isPlaying,
                  onTap: () {
                    if (isThisTrack) {
                      ref
                          .read(audioPlayerProvider.notifier)
                          .seekTo(ch.startOffset);
                    } else if (track != null) {
                      ref
                          .read(audioPlayerProvider.notifier)
                          .playTrack(track)
                          .then((_) {
                        ref
                            .read(audioPlayerProvider.notifier)
                            .seekTo(ch.startOffset);
                      });
                    }
                  },
                ),
          ],
        ],
      ),
    );
  }
}

class _ChapterRow extends StatelessWidget {
  const _ChapterRow({
    required this.timestamp,
    required this.title,
    required this.active,
    required this.playing,
    required this.onTap,
  });

  final String timestamp;
  final String title;
  final bool active;
  final bool playing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    final c = context.athenaColors;
    return InkWell(
      onTap: onTap,
      borderRadius: AthenaRadius.smAll,
      child: Padding(
        padding: const EdgeInsets.symmetric(
            vertical: AthenaSpace.sm, horizontal: AthenaSpace.xs),
        child: Row(
          children: [
            SizedBox(
              width: 48,
              child: Text(timestamp,
                  style: t.caption
                      .copyWith(color: active ? c.accent : c.textMuted)),
            ),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.body.copyWith(
                  fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                  color: active ? c.accent : c.textPrimary,
                ),
              ),
            ),
            Icon(
              active && playing
                  ? Icons.graphic_eq_rounded
                  : Icons.play_circle_outline_rounded,
              size: 20,
              color: active ? c.accent : c.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
