import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../audio_player_notifier.dart';

/// Persistent global mini-player docked directly above the navigation bar
/// across the primary app shell tabs, so researchers can listen to paper
/// briefings while browsing the feed, topics, digests, or saved papers.
class MiniAudioPlayer extends ConsumerWidget {
  const MiniAudioPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audioState = ref.watch(audioPlayerProvider);
    final track = audioState.currentTrack;

    if (track == null) {
      return const SizedBox.shrink();
    }

    final c = context.athenaColors;
    final t = context.athenaType;
    final notifier = ref.read(audioPlayerProvider.notifier);
    final chapterText = track.chapters.isNotEmpty
        ? ' · Ch. ${audioState.currentChapterIndex}'
        : '';
    final venueText = track.authorVenue.isNotEmpty
        ? track.authorVenue
        : 'Athena Audio Briefing';

    return KeyedSubtree(
      key: const Key('mini_audio_player'),
      child: AthenaDockSurface(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LinearProgressIndicator(
              value: audioState.progress,
              minHeight: 2,
              backgroundColor: c.borderSubtle,
              valueColor: AlwaysStoppedAnimation<Color>(c.accent),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AthenaSpace.md, vertical: AthenaSpace.xs),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      key: const Key('mini_audio_player_tap_area'),
                      onTap: () => context.push('/player'),
                      borderRadius: AthenaRadius.smAll,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            vertical: AthenaSpace.xs),
                        child: Row(
                          children: [
                            Icon(
                              audioState.isPlaying
                                  ? Icons.graphic_eq_rounded
                                  : Icons.headphones_rounded,
                              size: 22,
                              color: c.audioIndigo,
                            ),
                            const SizedBox(width: AthenaSpace.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(track.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: t.label),
                                  Text(
                                    '$venueText$chapterText',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: t.caption,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    key: const Key('mini_audio_player_skip_10'),
                    icon: const Icon(Icons.forward_10_rounded, size: 22),
                    color: c.textSecondary,
                    tooltip: 'Forward 10s',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => notifier.skipSeconds(10),
                  ),
                  IconButton(
                    key: const Key('mini_audio_player_play_pause'),
                    icon: Icon(
                        audioState.isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        size: 24),
                    color: c.accent,
                    tooltip: audioState.isPlaying ? 'Pause' : 'Play',
                    visualDensity: VisualDensity.compact,
                    onPressed: notifier.togglePlayPause,
                  ),
                  IconButton(
                    key: const Key('mini_audio_player_dismiss'),
                    icon: const Icon(Icons.close_rounded, size: 18),
                    color: c.textMuted,
                    tooltip: 'Dismiss player',
                    visualDensity: VisualDensity.compact,
                    onPressed: notifier.stopAndDismiss,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
