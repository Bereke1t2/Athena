import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../papers/domain/pdf_repository.dart';
import '../../domain/storage_models.dart';

class CachedPdfList extends StatelessWidget {
  const CachedPdfList({super.key, required this.files, required this.onDelete});

  final List<CachedPdfInfo> files;
  final void Function(String paperId) onDelete;

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    final c = context.athenaColors;

    if (files.isEmpty) {
      return AthenaCard(
        padding: const EdgeInsets.all(AthenaSpace.xl),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            children: [
              Icon(Icons.offline_pin_outlined, size: 40, color: c.textMuted),
              const SizedBox(height: AthenaSpace.md),
              Text('No Offline Papers Cached', style: t.label),
              const SizedBox(height: AthenaSpace.xs),
              Text(
                'Papers you open in the PDF reader or save for offline flight study will be listed here.',
                textAlign: TextAlign.center,
                style: t.caption,
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        for (final file in files)
          Padding(
            padding: const EdgeInsets.only(bottom: AthenaSpace.sm),
            child: AthenaCard(
              padding: const EdgeInsets.symmetric(horizontal: AthenaSpace.md),
              child: AthenaListTile(
                leading: Icon(Icons.picture_as_pdf_rounded,
                    color: c.textSecondary, size: 22),
                title: 'Paper ${file.paperId}',
                subtitle:
                    '${formatStorageBytes(file.sizeBytes)} · Cached ${file.modifiedAt.month}/${file.modifiedAt.day}/${file.modifiedAt.year}',
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.open_in_new_rounded, size: 20),
                      tooltip: 'Open PDF',
                      onPressed: () => context.push(
                          '/papers/${file.paperId}/pdf?url=&title=Paper%20${file.paperId}'),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, size: 20),
                      tooltip: 'Remove',
                      onPressed: () => onDelete(file.paperId),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
