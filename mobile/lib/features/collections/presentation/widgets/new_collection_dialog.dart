import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../collections_notifier.dart';
import 'collection_colors.dart';

Future<void> showNewCollectionDialog(BuildContext context, WidgetRef ref) {
  final nameController = TextEditingController();
  final descController = TextEditingController();
  String selectedColor = kCollectionColorPresets.first;
  bool isPublic = false;

  return showDialog<void>(
    context: context,
    builder: (dialogCtx) {
      return StatefulBuilder(
        builder: (context, setDialogState) {
          final t = context.athenaType;
          final c = context.athenaColors;
          return AlertDialog(
            backgroundColor: c.surfaceBase,
            title: Text('New Collection', style: t.title),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameController,
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: 'Collection Name',
                      hintText: 'e.g., Transformer Architectures',
                    ),
                  ),
                  const SizedBox(height: AthenaSpace.md),
                  TextField(
                    controller: descController,
                    decoration: const InputDecoration(
                      labelText: 'Description (optional)',
                      hintText: 'Notes on focus or reading list',
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: AthenaSpace.lg),
                  Text('Tag Color', style: t.label),
                  const SizedBox(height: AthenaSpace.sm),
                  Wrap(
                    spacing: AthenaSpace.sm,
                    runSpacing: AthenaSpace.sm,
                    children: [
                      for (final colorHex in kCollectionColorPresets)
                        GestureDetector(
                          onTap: () =>
                              setDialogState(() => selectedColor = colorHex),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: parseCollectionColor(colorHex),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: selectedColor == colorHex
                                    ? c.textPrimary
                                    : Colors.transparent,
                                width: 2,
                              ),
                            ),
                            child: selectedColor == colorHex
                                ? const Icon(Icons.check,
                                    size: 16, color: Colors.white)
                                : null,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AthenaSpace.md),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Public Collection', style: t.label),
                    subtitle: Text(
                      'Allow others with link to view papers and export citations',
                      style: t.caption,
                    ),
                    value: isPublic,
                    onChanged: (val) => setDialogState(() => isPublic = val),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(),
                  child: const Text('Cancel')),
              AthenaButton(
                label: 'Create',
                size: AthenaButtonSize.sm,
                onPressed: () async {
                  final name = nameController.text.trim();
                  if (name.isEmpty) return;
                  Navigator.of(dialogCtx).pop();
                  try {
                    await ref
                        .read(collectionsProvider.notifier)
                        .createCollection(
                          name: name,
                          description: descController.text.trim(),
                          color: selectedColor,
                          isPublic: isPublic,
                        );
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text('Failed to create collection: $e')),
                      );
                    }
                  }
                },
              ),
            ],
          );
        },
      );
    },
  );
}
