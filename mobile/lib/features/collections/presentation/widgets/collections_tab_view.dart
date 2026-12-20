import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../collections_notifier.dart';
import 'collection_card.dart';
import 'new_collection_dialog.dart';

class CollectionsTabView extends ConsumerWidget {
  const CollectionsTabView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(collectionsProvider);
    final t = context.athenaType;
    final c = context.athenaColors;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: c.accent,
        foregroundColor: c.onAccent,
        elevation: 0,
        icon: const Icon(Icons.create_new_folder_outlined, size: 20),
        label:
            Text('New Collection', style: t.label.copyWith(color: c.onAccent)),
        onPressed: () => showNewCollectionDialog(context, ref),
      ),
      body: state.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AthenaSpace.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline_rounded,
                    color: c.textSecondary, size: 40),
                const SizedBox(height: AthenaSpace.md),
                Text('Failed to load collections', style: t.titleSm),
                const SizedBox(height: AthenaSpace.sm),
                Text(err.toString(),
                    textAlign: TextAlign.center, style: t.caption),
                const SizedBox(height: AthenaSpace.lg),
                AthenaButton(
                  label: 'Retry',
                  icon: Icons.refresh_rounded,
                  variant: AthenaButtonVariant.secondary,
                  onPressed: () =>
                      ref.read(collectionsProvider.notifier).load(),
                ),
              ],
            ),
          ),
        ),
        data: (collections) {
          if (collections.isEmpty) {
            return EmptyView(
              icon: Icons.folder_special_rounded,
              title: 'No collections yet',
              subtitle:
                  'Organize research papers into themed collections, track reading lists, and export bibliographies.',
              action: AthenaButton(
                label: 'Create Collection',
                icon: Icons.add,
                onPressed: () => showNewCollectionDialog(context, ref),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              AthenaSpace.lg,
              AthenaSpace.lg,
              AthenaSpace.lg,
              96,
            ),
            itemCount: collections.length,
            separatorBuilder: (_, __) => const SizedBox(height: AthenaSpace.md),
            itemBuilder: (context, index) =>
                CollectionCard(collection: collections[index]),
          );
        },
      ),
    );
  }
}
