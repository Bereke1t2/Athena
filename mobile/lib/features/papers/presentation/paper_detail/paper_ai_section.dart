import 'package:flutter/material.dart';

import '../../../ai/presentation/paper_summary_card.dart';
import '../../domain/paper.dart';

class PaperAiSection extends StatelessWidget {
  const PaperAiSection({super.key, required this.paper});

  final PaperDetail paper;

  @override
  Widget build(BuildContext context) =>
      PaperSummaryCard(paperId: paper.summary.id);
}
