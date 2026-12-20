import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/storage_models.dart';

class StorageSummaryCard extends StatelessWidget {
  const StorageSummaryCard({super.key, required this.breakdown});

  final StorageBreakdown breakdown;

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    final b = breakdown;
    return AthenaCard(
      padding: const EdgeInsets.all(AthenaSpace.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Offline research storage', style: t.caption),
          const SizedBox(height: AthenaSpace.xs),
          Text(b.formattedTotalSize, style: t.display),
          const SizedBox(height: AthenaSpace.xl),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _Stat(
                  label: 'PDF PAPERS',
                  value: '${b.pdfCount}',
                  detail: b.formattedPdfSize),
              _Stat(
                  label: 'SEARCH CACHE',
                  value: '${b.searchHistoryCount}',
                  detail: 'Queries'),
              _Stat(
                  label: 'ANNOTATIONS',
                  value: '${b.annotationsCount}',
                  detail: 'Papers'),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.detail});

  final String label;
  final String value;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    return Column(
      children: [
        MetricStat(value: value, label: label),
        const SizedBox(height: AthenaSpace.xs),
        Text(detail, style: t.caption),
      ],
    );
  }
}
