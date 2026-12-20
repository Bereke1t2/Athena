import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/storage_models.dart';
import '../storage_notifier.dart';

class StorageActionsCard extends StatelessWidget {
  const StorageActionsCard({
    super.key,
    required this.breakdown,
    required this.notifier,
    required this.onConfirm,
  });

  final StorageBreakdown breakdown;
  final StorageNotifier notifier;
  final void Function(
      {required String title,
      required String content,
      required VoidCallback onConfirm}) onConfirm;

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    final b = breakdown;
    return AthenaCard(
      padding: const EdgeInsets.symmetric(horizontal: AthenaSpace.md),
      child: Column(
        children: [
          AthenaListTile(
            leading:
                Icon(Icons.picture_as_pdf_outlined, color: c.textSecondary),
            title: 'Clear All Cached PDFs',
            subtitle:
                'Removes all downloaded PDF documents (${b.formattedPdfSize})',
            trailing:
                Icon(Icons.chevron_right_rounded, size: 20, color: c.textMuted),
            onTap: b.pdfCount == 0
                ? null
                : () => onConfirm(
                      title: 'Clear Cached PDFs?',
                      content:
                          'This will remove all ${b.pdfCount} downloaded PDF files from your device. They can be re-downloaded at any time.',
                      onConfirm: () => notifier.clearAllPdfs(),
                    ),
          ),
          Divider(height: 1, color: c.borderSubtle),
          AthenaListTile(
            leading: Icon(Icons.history_rounded, color: c.textSecondary),
            title: 'Clear Search Query History',
            subtitle: '${b.searchHistoryCount} recent queries stored',
            trailing:
                Icon(Icons.chevron_right_rounded, size: 20, color: c.textMuted),
            onTap: b.searchHistoryCount == 0
                ? null
                : () => onConfirm(
                      title: 'Clear Search History?',
                      content:
                          'This will reset your recent search queries cache.',
                      onConfirm: () => notifier.clearSearchHistory(),
                    ),
          ),
          Divider(height: 1, color: c.borderSubtle),
          AthenaListTile(
            leading: Icon(Icons.delete_sweep_rounded, color: c.danger),
            title: 'Reset All Local Storage',
            subtitle: 'Clear both cached PDFs and search query caches',
            trailing:
                Icon(Icons.chevron_right_rounded, size: 20, color: c.textMuted),
            onTap: (b.pdfCount == 0 && b.searchHistoryCount == 0)
                ? null
                : () => onConfirm(
                      title: 'Reset Local Storage?',
                      content:
                          'This will erase all cached PDFs and query histories. Saved bookmarks and account data remain intact.',
                      onConfirm: () => notifier.clearAllStorage(),
                    ),
          ),
        ],
      ),
    );
  }
}
