import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';

class AudioSourcePicker extends StatelessWidget {
  const AudioSourcePicker(
      {super.key, required this.selected, required this.onChanged});

  final int selected;
  final ValueChanged<int> onChanged;

  static const _sources = [
    (
      'arXiv / DOI link',
      'ArXiv, Nature, OpenAlex, Crossref',
      Icons.link_rounded
    ),
    ('Paper PDF', 'Full manuscript & figures', Icons.picture_as_pdf_outlined),
    ('Research notes', 'Markdown, BibTeX, highlights', Icons.notes_rounded),
    ('Voice memo', 'Dictated thoughts & questions', Icons.mic_none_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    Widget card(int i) => Expanded(
          child: _SourceCard(
            title: _sources[i].$1,
            subtitle: _sources[i].$2,
            icon: _sources[i].$3,
            selected: selected == i,
            onTap: () => onChanged(i),
          ),
        );
    Widget row(int a, int b) => IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [card(a), const SizedBox(width: AthenaSpace.md), card(b)],
          ),
        );
    return Column(
      children: [
        row(0, 1),
        const SizedBox(height: AthenaSpace.md),
        row(2, 3),
      ],
    );
  }
}

class _SourceCard extends StatelessWidget {
  const _SourceCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    final t = context.athenaType;
    return AthenaCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AthenaSpace.md),
      radius: AthenaRadius.md,
      borderColor: selected ? c.accent : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: selected ? c.accent : c.textSecondary),
          const SizedBox(height: AthenaSpace.sm),
          Text(title, style: t.label),
          const SizedBox(height: AthenaSpace.xs),
          Text(subtitle, style: t.caption),
        ],
      ),
    );
  }
}
