import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ui/ui.dart';
import '../domain/paper.dart';

void showPaperExportModal(BuildContext context, PaperDetail paper) {
  showAthenaSheet<void>(
    context: context,
    title: 'Cite & Export Paper',
    builder: (_) => _PaperExportSheet(paper: paper),
  );
}

class _PaperExportSheet extends ConsumerStatefulWidget {
  const _PaperExportSheet({required this.paper});

  final PaperDetail paper;

  @override
  ConsumerState<_PaperExportSheet> createState() => _PaperExportSheetState();
}

class _PaperExportSheetState extends ConsumerState<_PaperExportSheet> {
  String _selectedFormat = 'bibtex';
  String? _content;
  bool _isLoading = false;
  String? _error;

  static const _formats = [
    ('bibtex', 'BibTeX'),
    ('apa', 'APA 7th'),
    ('mla', 'MLA 9th'),
    ('chicago', 'Chicago'),
    ('ris', 'RIS'),
    ('markdown', 'Markdown'),
  ];

  @override
  void initState() {
    super.initState();
    _fetchCitation(_selectedFormat);
  }

  Future<void> _fetchCitation(String format) async {
    setState(() {
      _isLoading = true;
      _error = null;
      _selectedFormat = format;
    });

    try {
      final repo = ref.read(paperRepositoryProvider);
      final text = await repo.exportCitation(widget.paper.summary.id, format);
      if (mounted) {
        if (_selectedFormat != format) return;
        setState(() {
          _content = text;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        if (_selectedFormat != format) return;
        setState(() {
          _error = 'Failed to generate citation';
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    final t = context.athenaType;
    final canCopy = _content != null && _content!.isNotEmpty;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AthenaSpace.sm,
          runSpacing: AthenaSpace.sm,
          children: [
            for (final f in _formats)
              AthenaChip(
                label: f.$2,
                selected: _selectedFormat == f.$1,
                onTap: () => _fetchCitation(f.$1),
              ),
          ],
        ),
        const SizedBox(height: AthenaSpace.lg),
        Container(
          constraints: const BoxConstraints(maxHeight: 220, minHeight: 100),
          padding: const EdgeInsets.all(AthenaSpace.md),
          decoration: BoxDecoration(
            color: c.surfaceSunken,
            borderRadius: AthenaRadius.mdAll,
            border: Border.all(color: c.borderSubtle),
          ),
          child: _isLoading
              ? Center(child: CircularProgressIndicator(color: c.accent))
              : (_error != null
                  ? Center(child: Text(_error!, style: t.bodySm.copyWith(color: c.danger)))
                  : SingleChildScrollView(
                      child: SelectableText(
                        _content ?? '',
                        style: t.caption.copyWith(
                          fontFamily: _selectedFormat == 'bibtex' || _selectedFormat == 'ris'
                              ? 'monospace'
                              : null,
                          height: 1.45,
                        ),
                      ),
                    )),
        ),
        const SizedBox(height: AthenaSpace.lg),
        AthenaButton(
          label: 'Copy Citation',
          icon: Icons.copy_rounded,
          expand: true,
          onPressed: canCopy
              ? () {
                  Clipboard.setData(ClipboardData(text: _content!));
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Copied ${_selectedFormat.toUpperCase()} to clipboard'),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                }
              : null,
        ),
      ],
    );
  }
}
