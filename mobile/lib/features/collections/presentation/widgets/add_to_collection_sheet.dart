import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../collections_notifier.dart';
import 'collection_colors.dart';

Future<void> showAddToCollectionSheet(
  BuildContext context, {
  required String paperId,
  required String paperTitle,
}) {
  return showAthenaSheet<void>(
    context: context,
    title: 'Add to Collection',
    builder: (_) =>
        AddToCollectionSheet(paperId: paperId, paperTitle: paperTitle),
  );
}

class AddToCollectionSheet extends ConsumerStatefulWidget {
  const AddToCollectionSheet({
    super.key,
    required this.paperId,
    required this.paperTitle,
  });

  final String paperId;
  final String paperTitle;

  @override
  ConsumerState<AddToCollectionSheet> createState() =>
      _AddToCollectionSheetState();
}

class _AddToCollectionSheetState extends ConsumerState<AddToCollectionSheet> {
  void _showCreateInline(BuildContext context) {
    final nameController = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('New Collection'),
        content: TextField(
          controller: nameController,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Collection Name',
            hintText: 'e.g., Attention & Transformers',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Cancel'),
          ),
          AthenaButton(
            label: 'Create & Add',
            size: AthenaButtonSize.sm,
            onPressed: () async {
              final name = nameController.text.trim();
              if (name.isEmpty) return;
              Navigator.of(dialogCtx).pop();

              try {
                final created = await ref
                    .read(collectionsProvider.notifier)
                    .createCollection(name: name);
                await ref
                    .read(collectionsProvider.notifier)
                    .addPaper(created.id, widget.paperId);
                ref.invalidate(paperMembershipsProvider(widget.paperId));
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Failed: $e')),
                  );
                }
              }
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    final c = context.athenaColors;
    final membershipsAsync =
        ref.watch(paperMembershipsProvider(widget.paperId));

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(widget.paperTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.bodySm),
            ),
            IconButton(
              icon: const Icon(Icons.create_new_folder_outlined, size: 22),
              tooltip: 'New Collection',
              onPressed: () => _showCreateInline(context),
            ),
          ],
        ),
        const SizedBox(height: AthenaSpace.sm),
        membershipsAsync.when(
          loading: () => const Center(
            child: Padding(
                padding: EdgeInsets.all(AthenaSpace.xl),
                child: CircularProgressIndicator()),
          ),
          error: (err, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AthenaSpace.lg),
              child: Text('Failed to load collections: $err', style: t.bodySm),
            ),
          ),
          data: (memberships) {
            if (memberships.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(AthenaSpace.xl),
                  child: Column(
                    children: [
                      Icon(Icons.folder_open_rounded,
                          size: 36, color: c.textMuted),
                      const SizedBox(height: AthenaSpace.md),
                      Text('No collections created yet', style: t.label),
                      const SizedBox(height: AthenaSpace.lg),
                      AthenaButton(
                        label: 'Create First Collection',
                        icon: Icons.add,
                        onPressed: () => _showCreateInline(context),
                      ),
                    ],
                  ),
                ),
              );
            }
            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: memberships.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(height: AthenaSpace.xs),
              itemBuilder: (context, index) {
                final mem = memberships[index];
                return CheckboxListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: AthenaSpace.sm),
                  activeColor: c.accent,
                  value: mem.containsPaper,
                  title: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                            color: parseCollectionColor(mem.color),
                            shape: BoxShape.circle),
                      ),
                      const SizedBox(width: AthenaSpace.sm),
                      Expanded(child: Text(mem.collectionName, style: t.body)),
                    ],
                  ),
                  onChanged: (checked) async {
                    try {
                      if (checked == true) {
                        await ref
                            .read(collectionsProvider.notifier)
                            .addPaper(mem.collectionId, widget.paperId);
                      } else {
                        await ref
                            .read(collectionsProvider.notifier)
                            .removePaper(mem.collectionId, widget.paperId);
                      }
                      ref.invalidate(paperMembershipsProvider(widget.paperId));
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Update failed: $e')),
                        );
                      }
                    }
                  },
                );
              },
            );
          },
        ),
      ],
    );
  }
}
