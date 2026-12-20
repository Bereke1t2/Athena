import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';

String formatAudioDuration(Duration d) {
  final m = d.inMinutes.toString().padLeft(2, '0');
  final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$m:$s';
}

class AudioCover extends StatelessWidget {
  const AudioCover({
    super.key,
    required this.isPlaying,
    required this.chapterLabel,
  });

  final bool isPlaying;
  final String chapterLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    final t = context.athenaType;
    return Container(
      height: 200,
      width: double.infinity,
      decoration: BoxDecoration(
        color: c.surfaceRaised,
        borderRadius: AthenaRadius.xlAll,
        border: Border.all(color: c.borderSubtle),
      ),
      child: Stack(
        children: [
          Center(
            child: Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: c.accentSubtle,
                border: Border.all(color: c.accent.withValues(alpha: 0.4)),
              ),
              child: Icon(
                isPlaying ? Icons.graphic_eq_rounded : Icons.headphones_rounded,
                size: 48,
                color: c.accent,
              ),
            ),
          ),
          Positioned(
            left: AthenaSpace.lg,
            right: AthenaSpace.lg,
            top: AthenaSpace.lg,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    chapterLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.caption,
                  ),
                ),
                const SizedBox(width: AthenaSpace.sm),
                const AthenaBadge(
                    label: 'AI research brief', tone: AthenaBadgeTone.ai),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AudioWaveform extends StatelessWidget {
  const AudioWaveform({super.key, required this.progress});

  final double progress;

  static const _heights = [
    12,
    18,
    26,
    14,
    30,
    22,
    16,
    28,
    34,
    20,
    14,
    24,
    32,
    18,
    10,
    22,
    30,
    16,
    26,
    34,
    18,
    12,
    28,
    20,
    14,
    26,
    32,
    18,
    12,
    24,
    16,
    10,
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    return SizedBox(
      height: 38,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          for (var i = 0; i < _heights.length; i++)
            Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 1.5),
                height: _heights[i].toDouble(),
                decoration: BoxDecoration(
                  color: (i / _heights.length) <= progress
                      ? c.accent
                      : c.borderSubtle,
                  borderRadius: AthenaRadius.smAll,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class AudioTransport extends StatelessWidget {
  const AudioTransport({
    super.key,
    required this.isPlaying,
    required this.onBack,
    required this.onToggle,
    required this.onForward,
  });

  final bool isPlaying;
  final VoidCallback onBack;
  final VoidCallback onToggle;
  final VoidCallback onForward;

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
            iconSize: 32,
            icon: const Icon(Icons.replay_10_rounded),
            onPressed: onBack),
        const SizedBox(width: AthenaSpace.xl),
        Material(
          color: c.accent,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onToggle,
            child: SizedBox(
              width: 64,
              height: 64,
              child: Icon(
                isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                size: 36,
                color: c.onAccent,
              ),
            ),
          ),
        ),
        const SizedBox(width: AthenaSpace.xl),
        IconButton(
            iconSize: 32,
            icon: const Icon(Icons.forward_10_rounded),
            onPressed: onForward),
      ],
    );
  }
}

class AudioUtilityPill extends StatelessWidget {
  const AudioUtilityPill({
    super.key,
    required this.label,
    this.icon,
    this.isActive = false,
    this.selected = false,
    this.onTap,
  });

  final String label;
  final IconData? icon;
  final bool isActive;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AthenaChip(
        label: label, icon: icon, selected: isActive || selected, onTap: onTap);
  }
}

class AudioChapterTile extends StatelessWidget {
  const AudioChapterTile({
    super.key,
    required this.number,
    required this.title,
    required this.timestamp,
    required this.isActive,
    required this.onTap,
  });

  final String number;
  final String title;
  final String timestamp;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    final t = context.athenaType;
    return InkWell(
      onTap: onTap,
      borderRadius: AthenaRadius.mdAll,
      child: Container(
        margin: const EdgeInsets.only(bottom: AthenaSpace.sm),
        padding: const EdgeInsets.symmetric(
            horizontal: AthenaSpace.lg, vertical: AthenaSpace.md),
        decoration: BoxDecoration(
          color: isActive ? c.surfaceBase : Colors.transparent,
          borderRadius: AthenaRadius.mdAll,
          border: Border.all(color: isActive ? c.accent : Colors.transparent),
        ),
        child: Row(
          children: [
            Text(number,
                style: t.caption
                    .copyWith(color: isActive ? c.accent : c.textSecondary)),
            const SizedBox(width: AthenaSpace.md),
            Expanded(
              child: Text(
                title,
                style: t.label.copyWith(
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w500),
              ),
            ),
            Text(timestamp, style: t.caption),
          ],
        ),
      ),
    );
  }
}

class AudioPullQuote extends StatelessWidget {
  const AudioPullQuote({
    super.key,
    required this.timestamp,
    required this.quote,
    required this.contextLabel,
    required this.onTap,
    required this.onSave,
  });

  final String timestamp;
  final String quote;
  final String contextLabel;
  final VoidCallback onTap;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    final t = context.athenaType;
    return AthenaCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AthenaBadge(
                  label: 'Smart marker · $timestamp', tone: AthenaBadgeTone.ai),
              IconButton(
                icon: Icon(Icons.bookmark_add_outlined,
                    size: 20, color: c.textSecondary),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: onSave,
              ),
            ],
          ),
          const SizedBox(height: AthenaSpace.md),
          Text('"$quote"', style: t.body.copyWith(fontStyle: FontStyle.italic)),
          const SizedBox(height: AthenaSpace.sm),
          Text('Tap to jump · $contextLabel', style: t.caption),
        ],
      ),
    );
  }
}
