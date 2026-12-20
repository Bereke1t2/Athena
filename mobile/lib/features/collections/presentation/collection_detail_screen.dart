import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/athena_top_bar.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/ui/ui.dart';
import '../../papers/domain/pdf_repository.dart';
import '../../storage/presentation/storage_notifier.dart';
import '../domain/collection.dart';
import 'collections_notifier.dart';
import 'widgets/collaborators_sheet.dart';
import 'widgets/collection_export_sheet.dart';
import 'widgets/collection_header.dart';
import 'widgets/collection_paper_tile.dart';

class CollectionDetailScreen extends ConsumerStatefulWidget {
  const CollectionDetailScreen({super.key, required this.collectionId});

  final String collectionId;

  @override
  ConsumerState<CollectionDetailScreen> createState() =>
      _CollectionDetailScreenState();
}

class _CollectionDetailScreenState
    extends ConsumerState<CollectionDetailScreen> {
  Future<void> _downloadForFlight(
      BuildContext context, List<CollectionPaper> papers) async {
    if (papers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('No papers in this collection to download')),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Preparing flight pack for ${papers.length} papers…'),
        duration: const Duration(seconds: 2),
      ),
    );

    final repo = ref.read(paperRepositoryProvider);
    final targets = <(String, String)>[];
    for (final p in papers) {
      try {
        final detail = await repo.getById(p.paperId);
        final url = resolvePdfUrl(detail);
        if (url != null && url.isNotEmpty) {
          targets.add((p.paperId, url));
        }
      } catch (_) {}
    }

    if (targets.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text(
                  'No open-access direct PDFs found for papers in this collection')),
        );
      }
      return;
    }

    final result = await ref
        .read(storageNotifierProvider.notifier)
        .downloadFlightPack(targets);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Flight Pack Ready: ${result.downloaded} downloaded, ${result.skipped} ready offline${result.failed > 0 ? ", ${result.failed} unavailable" : ""}',
          ),
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  void _openChat(Collection col) => context.push(
      '/collections/${col.id}/chat?title=${Uri.encodeComponent(col.name)}');

  void _openMembers(Collection col) => showCollaboratorsSheet(context, col);

  void _openExport(Collection col) => showCollectionExportSheet(
        context,
        collectionId: widget.collectionId,
        collectionName: col.name,
      );

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    final state = ref.watch(collectionDetailProvider(widget.collectionId));

    return state.when(
      loading: () => const AthenaScaffold(
        appBar: AthenaTopBar(title: 'Collection', showLeading: true),
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (err, _) => AthenaScaffold(
        appBar: const AthenaTopBar(title: 'Collection', showLeading: true),
        body: EmptyView(
          icon: Icons.error_outline_rounded,
          title: 'Collection Not Found',
          action: AthenaButton(
            label: 'Back to Library',
            variant: AthenaButtonVariant.secondary,
            onPressed: () => context.pop(),
          ),
        ),
      ),
      data: (data) {
        final col = data.collection;
        final papers = data.papers;

        return AthenaScaffold(
          appBar: AthenaTopBar(
            title: col.name,
            showLeading: true,
            actions: [
              IconButton(
                icon: const Icon(Icons.auto_awesome_rounded, size: 20),
                tooltip: 'Ask Collection',
                onPressed: () => _openChat(col),
              ),
              IconButton(
                icon: const Icon(Icons.group_outlined, size: 20),
                tooltip: 'Reading Group Members',
                onPressed: () => _openMembers(col),
              ),
              IconButton(
                icon: const Icon(Icons.flight_takeoff_rounded, size: 20),
                tooltip: 'Save for Offline Flight',
                onPressed: () => _downloadForFlight(context, papers),
              ),
              IconButton(
                icon: const Icon(Icons.ios_share_rounded, size: 20),
                tooltip: 'Export Citations',
                onPressed: () => _openExport(col),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(AthenaSpace.lg, AthenaSpace.lg,
                AthenaSpace.lg, AthenaSpace.xxl),
            children: [
              CollectionHeader(
                collection: col,
                paperCount: papers.length,
                onAsk: () => _openChat(col),
                onMembers: () => _openMembers(col),
                onExport: () => _openExport(col),
              ),
              const SizedBox(height: AthenaSpace.xl),
              Text('Papers in collection', style: t.titleSm),
              const SizedBox(height: AthenaSpace.md),
              if (papers.isEmpty)
                const AthenaCard(
                  padding: EdgeInsets.all(AthenaSpace.xl),
                  child: _EmptyPapers(),
                )
              else
                for (final cp in papers)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AthenaSpace.md),
                    child: CollectionPaperTile(
                      item: cp,
                      canEdit: col.userRole.canEditPapers,
                      onRemove: () async {
                        await ref
                            .read(collectionDetailProvider(widget.collectionId)
                                .notifier)
                            .removePaper(cp.paper.id);
                        await ref.read(collectionsProvider.notifier).load();
                      },
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }
}

class _EmptyPapers extends StatelessWidget {
  const _EmptyPapers();

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    final c = context.athenaColors;
    return Column(
      children: [
        Icon(Icons.post_add_rounded, size: 32, color: c.textMuted),
        const SizedBox(height: AthenaSpace.sm),
        Text('No papers in this collection', style: t.label),
        const SizedBox(height: AthenaSpace.xs),
        Text(
          'Open any research paper and tap the collection icon to add it here.',
          textAlign: TextAlign.center,
          style: t.caption,
        ),
      ],
    );
  }
}
