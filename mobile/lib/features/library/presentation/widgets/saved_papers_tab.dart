import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/prefs/saved_papers.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../papers/presentation/paper_audio_player_screen.dart';

class SavedPapersTab extends ConsumerWidget {
  const SavedPapersTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(savedPapersProvider);
    final t = context.athenaType;
    final c = context.athenaColors;

    if (saved.isEmpty) {
      return const EmptyView(
        icon: Icons.headphones_rounded,
        title: 'Your library is empty',
        subtitle:
            'Bookmark any research paper or audio episode to listen and study offline.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(
          horizontal: AthenaSpace.lg, vertical: AthenaSpace.sm),
      itemCount: saved.length,
      separatorBuilder: (_, __) => const SizedBox(height: AthenaSpace.sm),
      itemBuilder: (context, i) {
        final p = saved[i];
        return AthenaCard(
          onTap: () => context.push('/papers/${p.id}'),
          padding: const EdgeInsets.all(AthenaSpace.md),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.body.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: AthenaSpace.xs),
                    Text(
                      [
                        if (p.venue.isNotEmpty) p.venue,
                        if (p.year > 0) '${p.year}',
                        '${p.citedByCount} citations',
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.caption,
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.play_circle_outline_rounded, size: 28),
                color: c.textSecondary,
                tooltip: 'Play audio',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      fullscreenDialog: true,
                      builder: (_) => PaperAudioPlayerScreen(
                        title: p.title,
                        source: '${p.venue} · ${p.year}',
                      ),
                    ),
                  );
                },
              ),
              IconButton(
                icon: const Icon(Icons.bookmark, size: 20),
                color: c.accent,
                tooltip: 'Remove',
                onPressed: () =>
                    ref.read(savedPapersProvider.notifier).remove(p.id),
              ),
            ],
          ),
        );
      },
    );
  }
}
