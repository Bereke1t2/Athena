import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/athena_branding.dart';
import '../../../core/widgets/ui/ui.dart';
import '../domain/audio_playback.dart';
import '../domain/paper.dart';
import 'audio_player_notifier.dart';
import 'widgets/audio_player_parts.dart';

class PaperAudioPlayerScreen extends ConsumerStatefulWidget {
  const PaperAudioPlayerScreen({
    super.key,
    this.paper,
    this.title = 'Research Audio Digest',
    this.source = 'AI Research Brief',
  });

  final PaperSummary? paper;
  final String title;
  final String source;

  @override
  ConsumerState<PaperAudioPlayerScreen> createState() =>
      _PaperAudioPlayerScreenState();
}

class _PaperAudioPlayerScreenState
    extends ConsumerState<PaperAudioPlayerScreen> {
  void _snack(String message, {int seconds = 2}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: Duration(seconds: seconds)),
    );
  }

  void _showSpeedModal(BuildContext context, double currentSpeed) {
    showAthenaSheet<void>(
      context: context,
      title: 'Playback Speed',
      builder: (ctx) => Wrap(
        spacing: AthenaSpace.sm,
        runSpacing: AthenaSpace.sm,
        children: [
          for (final speed in const [0.8, 1.0, 1.2, 1.5, 1.75, 2.0])
            AthenaChip(
              label: '${speed}x',
              selected: (currentSpeed - speed).abs() < 0.05,
              onTap: () {
                ref.read(audioPlayerProvider.notifier).setSpeed(speed);
                Navigator.pop(ctx);
              },
            ),
        ],
      ),
    );
  }

  void _showSleepTimerModal(BuildContext context, int? currentMinutes) {
    showAthenaSheet<void>(
      context: context,
      title: 'Sleep Timer',
      builder: (ctx) => Wrap(
        spacing: AthenaSpace.sm,
        runSpacing: AthenaSpace.sm,
        children: [
          AthenaChip(
            label: 'Off',
            selected: currentMinutes == null,
            onTap: () {
              ref.read(audioPlayerProvider.notifier).setSleepTimer(null);
              Navigator.pop(ctx);
            },
          ),
          for (final mins in const [15, 30, 45, 60])
            AthenaChip(
              label: '$mins min',
              selected: currentMinutes == mins,
              onTap: () {
                ref.read(audioPlayerProvider.notifier).setSleepTimer(mins);
                Navigator.pop(ctx);
                _snack('Sleep timer set for $mins minutes');
              },
            ),
        ],
      ),
    );
  }

  void _seekFromDrag(double dx, double width) {
    final x = dx.clamp(0.0, width);
    ref.read(audioPlayerProvider.notifier).seekToProgress(x / width);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    final t = context.athenaType;
    final notifier = ref.read(audioPlayerProvider.notifier);
    final audioState = ref.watch(audioPlayerProvider);
    final track = audioState.currentTrack ??
        AudioTrack(
          id: 'placeholder',
          title: widget.paper?.title ?? widget.title,
          authorVenue: widget.paper?.venueName ?? widget.source,
          totalDuration: const Duration(minutes: 18, seconds: 30),
        );

    final position = audioState.currentPosition;
    final total = track.totalDuration;
    final remaining = total > position ? total - position : Duration.zero;
    final currentChapter = audioState.currentChapterIndex;
    final chapterCount = track.chapters.isNotEmpty ? track.chapters.length : 3;

    return AthenaScaffold(
      maxWidth: 640,
      appBar: AppBar(
        backgroundColor: c.canvas,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 30),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Now playing · chapter $currentChapter of $chapterCount',
          style: t.caption,
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.queue_music_rounded),
            tooltip: 'Queue',
            onPressed: () =>
                _snack('${audioState.queue.length} items in upcoming queue'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
            horizontal: AthenaSpace.lg, vertical: AthenaSpace.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedEntrance(
              delay: const Duration(milliseconds: 50),
              child: AudioCover(
                isPlaying: audioState.isPlaying,
                chapterLabel: 'Chapter $currentChapter / $chapterCount',
              ),
            ),
            const SizedBox(height: AthenaSpace.lg),
            AnimatedEntrance(
              delay: const Duration(milliseconds: 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(track.title,
                      style: t.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: AthenaSpace.xs),
                  Text(track.authorVenue, style: t.bodySm),
                ],
              ),
            ),
            const SizedBox(height: AthenaSpace.lg),
            AnimatedEntrance(
              delay: const Duration(milliseconds: 150),
              child: Column(
                children: [
                  LayoutBuilder(
                    builder: (context, box) => GestureDetector(
                      onHorizontalDragUpdate: (d) =>
                          _seekFromDrag(d.localPosition.dx, box.maxWidth),
                      onTapDown: (d) =>
                          _seekFromDrag(d.localPosition.dx, box.maxWidth),
                      child: AudioWaveform(progress: audioState.progress),
                    ),
                  ),
                  const SizedBox(height: AthenaSpace.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(formatAudioDuration(position), style: t.caption),
                      Text('-${formatAudioDuration(remaining)}',
                          style: t.caption),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AthenaSpace.md),
            AnimatedEntrance(
              delay: const Duration(milliseconds: 200),
              child: AudioTransport(
                isPlaying: audioState.isPlaying,
                onBack: () => notifier.skipSeconds(-10),
                onToggle: notifier.togglePlayPause,
                onForward: () => notifier.skipSeconds(10),
              ),
            ),
            const SizedBox(height: AthenaSpace.lg),
            AnimatedEntrance(
              delay: const Duration(milliseconds: 250),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AudioUtilityPill(
                      label: '${audioState.speed}x',
                      selected: true,
                      onTap: () => _showSpeedModal(context, audioState.speed),
                    ),
                    const SizedBox(width: AthenaSpace.sm),
                    AudioUtilityPill(
                      label: audioState.sleepTimerMinutes != null
                          ? 'Sleep · ${audioState.sleepTimerMinutes}m'
                          : 'Sleep',
                      icon: Icons.bedtime_outlined,
                      isActive: audioState.sleepTimerMinutes != null,
                      onTap: () => _showSleepTimerModal(
                          context, audioState.sleepTimerMinutes),
                    ),
                    const SizedBox(width: AthenaSpace.sm),
                    AudioUtilityPill(
                      label: 'Transcript',
                      icon: Icons.notes_rounded,
                      onTap: () =>
                          _snack('Opening full interactive transcript…'),
                    ),
                    const SizedBox(width: AthenaSpace.sm),
                    AudioUtilityPill(
                      label: 'AirPlay',
                      icon: Icons.cast_rounded,
                      onTap: () =>
                          _snack('Scanning for AirPlay & Cast devices…'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AthenaSpace.xl),
            if (track.pullQuote != null)
              AnimatedEntrance(
                delay: const Duration(milliseconds: 300),
                child: AudioPullQuote(
                  timestamp: formatAudioDuration(track.pullQuote!.timestamp),
                  quote: track.pullQuote!.quote,
                  contextLabel: track.pullQuote!.context,
                  onTap: () {
                    notifier.seekTo(track.pullQuote!.timestamp);
                    _snack('Jumped to ${track.pullQuote!.context}', seconds: 1);
                  },
                  onSave: () =>
                      _snack('Saved pull quote to your research highlights!'),
                ),
              ),
            const SizedBox(height: AthenaSpace.xl),
            AnimatedEntrance(
              delay: const Duration(milliseconds: 350),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeader(title: 'Chapters'),
                  for (final ch in track.chapters)
                    AudioChapterTile(
                      number: ch.index.toString().padLeft(2, '0'),
                      title: ch.title,
                      timestamp: formatAudioDuration(ch.startOffset),
                      isActive: ch.index == currentChapter,
                      onTap: () => notifier.seekToChapter(ch.index),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AthenaSpace.xl),
          ],
        ),
      ),
    );
  }
}
