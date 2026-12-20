import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/comparison_models.dart';

class ComparisonPaperCard extends StatelessWidget {
  const ComparisonPaperCard({super.key, required this.item, this.onRemove});

  final ComparisonMatrixItem item;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    final t = context.athenaType;
    final meta =
        '${item.venue.isNotEmpty ? item.venue : "arXiv"} · ${item.year > 0 ? item.year : "Recent"}${item.authors.isNotEmpty ? " · ${item.authors.join(', ')}" : ""}';
    return AthenaCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      onTap: () => context.push('/papers/${item.paperId}'),
                      child: Text(item.title, style: t.titleSm),
                    ),
                    const SizedBox(height: AthenaSpace.xs),
                    Text(meta, style: t.caption),
                  ],
                ),
              ),
              if (onRemove != null)
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 20),
                  tooltip: 'Remove from comparison',
                  onPressed: onRemove,
                ),
            ],
          ),
          const SizedBox(height: AthenaSpace.md),
          if (item.keyTakeaway.isNotEmpty)
            _Attribute(label: 'Key takeaway', content: item.keyTakeaway),
          if (item.methodology.isNotEmpty)
            _Attribute(label: 'Methodology', content: item.methodology),
          if (item.strengths.isNotEmpty)
            _Bullets(
                label: 'Strengths', color: c.success, items: item.strengths),
          if (item.limitations.isNotEmpty)
            _Bullets(
                label: 'Limitations', color: c.danger, items: item.limitations),
        ],
      ),
    );
  }
}

class _Attribute extends StatelessWidget {
  const _Attribute({required this.label, required this.content});

  final String label;
  final String content;

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    return Padding(
      padding: const EdgeInsets.only(bottom: AthenaSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: t.caption),
          const SizedBox(height: AthenaSpace.xs),
          Text(content,
              style:
                  t.bodySm.copyWith(color: context.athenaColors.textPrimary)),
        ],
      ),
    );
  }
}

class _Bullets extends StatelessWidget {
  const _Bullets(
      {required this.label, required this.color, required this.items});

  final String label;
  final Color color;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    return Padding(
      padding: const EdgeInsets.only(bottom: AthenaSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: t.caption.copyWith(color: color)),
          const SizedBox(height: AthenaSpace.xs),
          for (final it in items)
            Padding(
              padding: const EdgeInsets.only(bottom: AthenaSpace.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(
                        top: AthenaSpace.sm, right: AthenaSpace.sm),
                    child: Container(
                      width: 4,
                      height: 4,
                      decoration:
                          BoxDecoration(color: color, shape: BoxShape.circle),
                    ),
                  ),
                  Expanded(
                    child: Text(it,
                        style: t.bodySm
                            .copyWith(color: context.athenaColors.textPrimary)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
