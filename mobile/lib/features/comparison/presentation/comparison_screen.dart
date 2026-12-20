import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di.dart';
import '../../../core/prefs/saved_papers.dart';
import '../../../core/widgets/athena_top_bar.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/ui/ui.dart';
import '../domain/comparison_models.dart';
import 'comparison_tray_notifier.dart';
import 'widgets/add_paper_sheet.dart';
import 'widgets/comparison_insufficient_view.dart';
import 'widgets/comparison_loading_view.dart';
import 'widgets/comparison_report_view.dart';

class ComparisonScreen extends ConsumerStatefulWidget {
  const ComparisonScreen({super.key, this.initialPaperIds = const []});

  final List<String> initialPaperIds;

  @override
  ConsumerState<ComparisonScreen> createState() => _ComparisonScreenState();
}

class _ComparisonScreenState extends ConsumerState<ComparisonScreen> {
  late List<String> _paperIds;
  Future<ComparisonReport>? _reportFuture;
  final _customIdController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _paperIds = List.from(widget.initialPaperIds);
    if (_paperIds.isEmpty) {
      final trayIds = ref.read(comparisonTrayProvider).paperIds;
      if (trayIds.isNotEmpty) {
        _paperIds = List.from(trayIds);
      }
    }
    _triggerComparison();
  }

  @override
  void dispose() {
    _customIdController.dispose();
    super.dispose();
  }

  void _triggerComparison() {
    if (_paperIds.length >= 2) {
      final repo = ref.read(comparisonRepositoryProvider);
      setState(() {
        _reportFuture = repo.comparePapers(_paperIds);
      });
    } else {
      setState(() {
        _reportFuture = null;
      });
    }
  }

  void _addPaperId(String id) {
    if (!_paperIds.contains(id) && _paperIds.length < 4) {
      setState(() {
        _paperIds.add(id);
      });
      _triggerComparison();
    }
  }

  void _removePaperId(String id) {
    setState(() {
      _paperIds.remove(id);
    });
    _triggerComparison();
  }

  void _addAllFromTray() {
    final tray = ref.read(comparisonTrayProvider);
    setState(() {
      for (final it in tray.items) {
        if (!_paperIds.contains(it.paperId) && _paperIds.length < 4) {
          _paperIds.add(it.paperId);
        }
      }
    });
    _triggerComparison();
  }

  void _showAddPaper(BuildContext context) {
    final saved = ref.read(savedPapersProvider);
    final tray = ref.read(comparisonTrayProvider);
    showAddPaperSheet(
      context,
      saved: saved.where((p) => !_paperIds.contains(p.id)).toList(),
      tray: tray.items.where((p) => !_paperIds.contains(p.paperId)).toList(),
      onAdd: _addPaperId,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AthenaScaffold(
      appBar: AthenaTopBar(
        title: 'Paper comparison',
        centerTitle: true,
        actions: [
          if (_paperIds.length < 4)
            AthenaCircularIconButton(
              icon: Icons.add_rounded,
              tooltip: 'Add Paper to Compare',
              onPressed: () => _showAddPaper(context),
            ),
        ],
      ),
      body: _paperIds.length < 2
          ? ComparisonInsufficientView(
              selectedIds: _paperIds,
              tray: ref.watch(comparisonTrayProvider),
              saved: ref.watch(savedPapersProvider),
              idController: _customIdController,
              onAdd: _addPaperId,
              onRemove: _removePaperId,
              onAddAllFromTray: _addAllFromTray,
            )
          : FutureBuilder<ComparisonReport>(
              future: _reportFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return ComparisonLoadingView(paperCount: _paperIds.length);
                }
                if (snapshot.hasError) {
                  return ErrorView(
                    failure: snapshot.error!,
                    onRetry: _triggerComparison,
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: Text('No comparison available'));
                }
                return ComparisonReportView(
                  report: snapshot.data!,
                  onRegenerate: _triggerComparison,
                  onRemove: _removePaperId,
                );
              },
            ),
    );
  }
}
