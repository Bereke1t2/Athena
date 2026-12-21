import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../collections_notifier.dart';

Future<void> showCollectionExportSheet(
  BuildContext context, {
  required String collectionId,
  required String collectionName,
}) {
  return showAthenaSheet<void>(
    context: context,
    title: 'Export Bibliography',
    builder: (_) => CollectionExportSheet(
        collectionId: collectionId, collectionName: collectionName),
  );
}

class CollectionExportSheet extends ConsumerStatefulWidget {
  const CollectionExportSheet(
      {super.key, required this.collectionId, required this.collectionName});

  final String collectionId;
  final String collectionName;

  @override
  ConsumerState<CollectionExportSheet> createState() =>
      _CollectionExportSheetState();
}

class _CollectionExportSheetState extends ConsumerState<CollectionExportSheet> {
  static const _formats = ['bibtex', 'ris', 'apa', 'mla', 'markdown'];

  String _format = 'bibtex';
  bool _exporting = false;
  String? _content;

  Future<void> _generate() async {
    setState(() => _exporting = true);
    try {
      final content = await ref
          .read(collectionDetailProvider(widget.collectionId).notifier)
          .exportCitations(format: _format);
      if (mounted) {
        setState(() {
          _exporting = false;
          _content = content;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _exporting = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Export failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    final c = context.athenaColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
            'Export all papers in "${widget.collectionName}" to citation formats.',
            style: t.bodySm),
        const SizedBox(height: AthenaSpace.lg),
        Text('Format', style: t.label),
        const SizedBox(height: AthenaSpace.sm),
        Wrap(
          spacing: AthenaSpace.sm,
          runSpacing: AthenaSpace.sm,
          children: [
            for (final fmt in _formats)
              AthenaChip(
                label: fmt.toUpperCase(),
                selected: _format == fmt,
                onTap: () => setState(() {
                  _format = fmt;
                  _content = null;
                }),
              ),
          ],
        ),
        const SizedBox(height: AthenaSpace.lg),
        if (_content != null) ...[
          Container(
            constraints: const BoxConstraints(maxHeight: 180),
            width: double.infinity,
            padding: const EdgeInsets.all(AthenaSpace.md),
            decoration: BoxDecoration(
              color: c.surfaceSunken,
              borderRadius: AthenaRadius.mdAll,
              border: Border.all(color: c.borderSubtle),
            ),
            child: SingleChildScrollView(
              child: SelectableText(_content!,
                  style: t.caption.copyWith(fontFamily: 'monospace')),
            ),
          ),
          const SizedBox(height: AthenaSpace.md),
          AthenaButton(
            label: 'Copy to Clipboard',
            icon: Icons.copy_rounded,
            expand: true,
            onPressed: () {
              Clipboard.setData(ClipboardData(text: _content!));
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Bibliography copied to clipboard')),
              );
            },
          ),
        ] else
          AthenaButton(
            label: _exporting ? 'Generating...' : 'Generate Citation',
            icon: Icons.download_rounded,
            loading: _exporting,
            expand: true,
            onPressed: _exporting ? null : _generate,
          ),
        const SizedBox(height: AthenaSpace.sm),
      ],
    );
  }
}
