import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../history/domain/reading_history.dart';
import '../../../papers/domain/audio_playback.dart';

class FeedContinueSection extends StatelessWidget {
  const FeedContinueSection({
    super.key,
    required this.tracks,
    required this.playingTrackId,
    required this.reading,
    required this.onPlay,
    required this.onOpenTrack,
    required this.onOpenPaper,
    required this.onSeeAll,
  });

  final List<AudioTrack> tracks;
  final String? playingTrackId;
  final HistoryEntry? reading;
  final ValueChanged<AudioTrack> onPlay;
  final ValueChanged<AudioTrack> onOpenTrack;
  final ValueChanged<String> onOpenPaper;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AthenaSpace.xl, AthenaSpace.lg, AthenaSpace.xl, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
              title: 'Continue', actionLabel: 'See all', onAction: onSeeAll),
          if (reading != null)
            AthenaListTile(
              title: reading!.paper.title,
              subtitle: 'Reading · ${reading!.progressPercent.round()}% done',
              leading: Icon(Icons.menu_book_rounded, color: c.textSecondary),
              trailing: Icon(Icons.chevron_right_rounded, color: c.textMuted),
              onTap: () => onOpenPaper(reading!.paper.id),
            ),
          for (final track in tracks)
            AthenaListTile(
              title: track.title,
              subtitle:
                  '${track.authorVenue} · ${track.totalDuration.inMinutes}m digest',
              leading: Icon(
                playingTrackId == track.id
                    ? Icons.graphic_eq_rounded
                    : Icons.headphones_outlined,
                color: c.audioIndigo,
              ),
              trailing: AthenaIconButton(
                icon: playingTrackId == track.id
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
                tooltip: playingTrackId == track.id ? 'Pause' : 'Play',
                size: 36,
                iconSize: 18,
                onPressed: () => onPlay(track),
              ),
              onTap: () => onOpenTrack(track),
            ),
        ],
      ),
    );
  }
}
