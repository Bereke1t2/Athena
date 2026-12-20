import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/citation_graph.dart';

final paperCitationGraphProvider =
    FutureProvider.family<CitationGraph, ({String id, int depth})>(
        (ref, arg) async {
  final graph = await ref
      .watch(paperRepositoryProvider)
      .getCitationGraph(arg.id, depth: arg.depth);
  if (graph.nodes.length <= 1) {
    try {
      final related = await ref
          .watch(paperRepositoryProvider)
          .getRelated(arg.id, limit: 12);
      if (related.isNotEmpty) {
        final seedNode = graph.nodes.isNotEmpty
            ? graph.nodes.first
            : CitationGraphNode(
                id: arg.id, title: 'Seed Research', isSeed: true);
        final nodes = <CitationGraphNode>[seedNode];
        final edges = <CitationGraphEdge>[];
        for (final p in related) {
          nodes.add(CitationGraphNode(
            id: p.id,
            title: p.title,
            year: p.year,
            venueName: p.venueName,
            citedByCount: p.citedByCount,
            depth: 1,
            isSeed: false,
          ));
          edges.add(CitationGraphEdge(
            source: arg.id,
            target: p.id,
            isInfluential: p.citedByCount > 50,
            stance: 'mentions',
            context: 'Connected research network',
          ));
        }
        return CitationGraph(
          rootId: arg.id,
          depth: arg.depth,
          nodes: nodes,
          edges: edges,
          totalNodes: nodes.length,
          totalEdges: edges.length,
        );
      }
    } catch (_) {}
  }
  return graph;
});

class CitationGraphExplorerCard extends ConsumerStatefulWidget {
  const CitationGraphExplorerCard({super.key, required this.paperId});

  final String paperId;

  @override
  ConsumerState<CitationGraphExplorerCard> createState() =>
      _CitationGraphExplorerCardState();
}

class _CitationGraphExplorerCardState
    extends ConsumerState<CitationGraphExplorerCard> {
  int _depth = 1;
  bool _isExpanded = false;
  bool _isVisualView = true;

  @override
  Widget build(BuildContext context) {
    final async = ref
        .watch(paperCitationGraphProvider((id: widget.paperId, depth: _depth)));

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: () => setState(() => _isExpanded = !_isExpanded),
              borderRadius: BorderRadius.circular(8),
              child: Row(
                children: [
                  Icon(Icons.hub_rounded,
                      size: 18, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Citation Network Graph',
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  async.when(
                    data: (g) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color:
                            context.athenaColors.accent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${g.totalNodes} papers · ${g.totalEdges} links',
                        style: context.athenaType.caption.copyWith(
                            fontWeight: FontWeight.w800,
                            color: context.athenaColors.accent),
                      ),
                    ),
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const SizedBox.shrink(),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                      _isExpanded
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      size: 20),
                ],
              ),
            ),
            if (_isExpanded) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          ChoiceChip(
                            label: Text('1-Hop Direct',
                                style: context.athenaType.caption
                                    .copyWith(color: context.athenaType.color)),
                            selected: _depth == 1,
                            onSelected: (val) {
                              if (val) setState(() => _depth = 1);
                            },
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: Text('2-Hop Extended',
                                style: context.athenaType.caption
                                    .copyWith(color: context.athenaType.color)),
                            selected: _depth == 2,
                            onSelected: (val) {
                              if (val) setState(() => _depth = 2);
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Toggle between Visual Graph and List View
                  Container(
                    decoration: BoxDecoration(
                      color: context.athenaColors.surfaceSunken,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: context.athenaColors.borderSubtle,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        InkWell(
                          onTap: () => setState(() => _isVisualView = true),
                          borderRadius: const BorderRadius.horizontal(
                              left: Radius.circular(8)),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: _isVisualView
                                  ? (context.athenaColors.surfaceBase)
                                  : Colors.transparent,
                              borderRadius: const BorderRadius.horizontal(
                                  left: Radius.circular(8)),
                            ),
                            child: Icon(
                              Icons.hub_rounded,
                              size: 15,
                              color: _isVisualView
                                  ? context.athenaColors.accent
                                  : (context.athenaColors.textSecondary),
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: () => setState(() => _isVisualView = false),
                          borderRadius: const BorderRadius.horizontal(
                              right: Radius.circular(8)),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: !_isVisualView
                                  ? (context.athenaColors.surfaceBase)
                                  : Colors.transparent,
                              borderRadius: const BorderRadius.horizontal(
                                  right: Radius.circular(8)),
                            ),
                            child: Icon(
                              Icons.view_list_rounded,
                              size: 15,
                              color: !_isVisualView
                                  ? context.athenaColors.accent
                                  : (context.athenaColors.textSecondary),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              async.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child:
                      Center(child: CircularProgressIndicator(strokeWidth: 2)),
                ),
                error: (e, _) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'Could not load citation network graph.',
                    style: context.athenaType.caption
                        .copyWith(color: Theme.of(context).colorScheme.error),
                  ),
                ),
                data: (graph) {
                  final nonSeedNodes =
                      graph.nodes.where((n) => !n.isSeed).toList();
                  if (nonSeedNodes.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'No multi-hop citation connections found for this paper yet.',
                        style: context.athenaType.caption.copyWith(
                            color: context.athenaColors.textSecondary),
                      ),
                    );
                  }

                  if (_isVisualView) {
                    return _InteractiveCitationGraphCanvas(
                      graph: graph,
                      seedPaperId: widget.paperId,
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          'Connected research nodes',
                          style: context.athenaType.caption.copyWith(
                              fontWeight: FontWeight.w800,
                              color: context.athenaColors.textSecondary),
                        ),
                      ),
                      for (final node in nonSeedNodes.take(8)) ...[
                        Builder(
                          builder: (context) {
                            final edge = graph.edges.firstWhere(
                              (e) =>
                                  (e.source == node.id &&
                                      e.target == graph.rootId) ||
                                  (e.target == node.id &&
                                      e.source == graph.rootId),
                              orElse: () => const CitationGraphEdge(
                                  source: '', target: ''),
                            );
                            return InkWell(
                              onTap: () => context.push('/papers/${node.id}'),
                              borderRadius: BorderRadius.circular(8),
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: node.depth == 1
                                            ? AthenaPalette.blue
                                                .withValues(alpha: 0.15)
                                            : AthenaPalette.violet
                                                .withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        node.depth == 1 ? 'HOP 1' : 'HOP 2',
                                        style: context.athenaType.caption
                                            .copyWith(
                                                fontWeight: FontWeight.w800,
                                                color: node.depth == 1
                                                    ? AthenaPalette.blueSoft
                                                    : AthenaPalette.violetSoft),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            node.title,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: context.athenaType.caption
                                                .copyWith(
                                                    fontWeight: FontWeight.w700,
                                                    color: context
                                                        .athenaType.color),
                                          ),
                                          const SizedBox(height: 2),
                                          Wrap(
                                            spacing: 6,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: [
                                              Text(
                                                '${node.venueName.isNotEmpty ? node.venueName : "arXiv"} · ${node.year > 0 ? node.year : "Recent"} · ${node.citedByCount} citations',
                                                style: context
                                                    .athenaType.caption
                                                    .copyWith(
                                                        color: context
                                                            .athenaColors
                                                            .textSecondary),
                                              ),
                                              if (edge.stance == 'supports')
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      horizontal: 5,
                                                      vertical: 1),
                                                  decoration: BoxDecoration(
                                                    color: AthenaPalette.mint
                                                        .withValues(alpha: 0.2),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            4),
                                                  ),
                                                  child: Text('✓ Supports',
                                                      style: context
                                                          .athenaType.caption
                                                          .copyWith(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                              color:
                                                                  AthenaPalette
                                                                      .emerald)),
                                                ),
                                              if (edge.stance == 'contradicts')
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      horizontal: 5,
                                                      vertical: 1),
                                                  decoration: BoxDecoration(
                                                    color: AthenaPalette
                                                        .coralSoft
                                                        .withValues(alpha: 0.2),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            4),
                                                  ),
                                                  child: Text('⚠ Contradicts',
                                                      style: context
                                                          .athenaType.caption
                                                          .copyWith(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                              color:
                                                                  AthenaPalette
                                                                      .red)),
                                                ),
                                              if (edge.isInfluential)
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      horizontal: 5,
                                                      vertical: 1),
                                                  decoration: BoxDecoration(
                                                    color: context
                                                        .athenaColors.accent
                                                        .withValues(alpha: 0.2),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            4),
                                                  ),
                                                  child: Text('★ Influential',
                                                      style: context
                                                          .athenaType.caption
                                                          .copyWith(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                              color: context
                                                                  .athenaColors
                                                                  .accent)),
                                                ),
                                            ],
                                          ),
                                          if (edge.context.isNotEmpty) ...[
                                            const SizedBox(height: 4),
                                            Text(
                                              '"${edge.context}"',
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: context.athenaType.caption
                                                  .copyWith(
                                                      fontStyle:
                                                          FontStyle.italic,
                                                      color: context
                                                          .athenaColors
                                                          .textSecondary),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    const Icon(Icons.chevron_right_rounded,
                                        size: 18),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                        if (node != nonSeedNodes.take(8).last)
                          Divider(
                              height: 1,
                              color: Theme.of(context)
                                  .colorScheme
                                  .outlineVariant
                                  .withValues(alpha: 0.3)),
                      ],
                    ],
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InteractiveCitationGraphCanvas extends StatefulWidget {
  const _InteractiveCitationGraphCanvas({
    required this.graph,
    required this.seedPaperId,
  });

  final CitationGraph graph;
  final String seedPaperId;

  @override
  State<_InteractiveCitationGraphCanvas> createState() =>
      _InteractiveCitationGraphCanvasState();
}

class _InteractiveCitationGraphCanvasState
    extends State<_InteractiveCitationGraphCanvas> {
  String? _selectedNodeId;
  final TransformationController _transformController =
      TransformationController();

  @override
  void initState() {
    super.initState();
    _selectedNodeId = widget.seedPaperId;
  }

  @override
  void didUpdateWidget(covariant _InteractiveCitationGraphCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.seedPaperId != widget.seedPaperId) {
      _selectedNodeId = widget.seedPaperId;
    }
  }

  Map<String, Offset> _computePositions(Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final map = <String, Offset>{};
    final seed = widget.graph.nodes.where((n) => n.isSeed).toList();
    final seedId = seed.isNotEmpty ? seed.first.id : widget.graph.rootId;
    map[seedId] = center;

    final hop1 =
        widget.graph.nodes.where((n) => !n.isSeed && n.depth <= 1).toList();
    final hop2 =
        widget.graph.nodes.where((n) => !n.isSeed && n.depth > 1).toList();

    const r1 = 78.0;
    for (int i = 0; i < hop1.length; i++) {
      final angle = (2 * math.pi * i / (hop1.isNotEmpty ? hop1.length : 1)) -
          (math.pi / 2);
      map[hop1[i].id] = Offset(
        center.dx + r1 * math.cos(angle),
        center.dy + r1 * math.sin(angle),
      );
    }

    const r2 = 120.0;
    for (int j = 0; j < hop2.length; j++) {
      final angle =
          (2 * math.pi * (j + 0.5) / (hop2.isNotEmpty ? hop2.length : 1)) -
              (math.pi / 2);
      map[hop2[j].id] = Offset(
        center.dx + r2 * math.cos(angle),
        center.dy + r2 * math.sin(angle),
      );
    }
    return map;
  }

  CitationGraphNode? _findClosestNode(Offset pos, Size size) {
    final positions = _computePositions(size);
    CitationGraphNode? closest;
    double minDistance = 32.0;
    for (final node in widget.graph.nodes) {
      final nodePos = positions[node.id];
      if (nodePos != null) {
        final dist = (nodePos - pos).distance;
        if (dist < minDistance) {
          minDistance = dist;
          closest = node;
        }
      }
    }
    return closest;
  }

  @override
  Widget build(BuildContext context) {
    final selectedNode = widget.graph.nodes.firstWhere(
      (n) => n.id == _selectedNodeId,
      orElse: () => widget.graph.nodes.firstWhere(
        (n) => n.isSeed,
        orElse: () => widget.graph.nodes.first,
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: context.athenaColors.surfaceSunken,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: context.athenaColors.borderSubtle,
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                _LegendDot(color: context.athenaColors.accent, label: 'Seed'),
                const SizedBox(width: 10),
                const _LegendDot(color: AthenaPalette.blue, label: 'Hop 1'),
                const SizedBox(width: 10),
                const _LegendDot(color: AthenaPalette.violet, label: 'Hop 2'),
                const Spacer(),
                InkWell(
                  onTap: () => _transformController.value = Matrix4.identity(),
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.center_focus_strong_rounded,
                            size: 14,
                            color: context.athenaColors.textSecondary),
                        const SizedBox(width: 4),
                        Text(
                          'Center',
                          style: context.athenaType.caption.copyWith(
                              fontWeight: FontWeight.w700,
                              color: context.athenaColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: context.athenaColors.borderSubtle),
          SizedBox(
            height: 250,
            width: double.infinity,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: InteractiveViewer(
                transformationController: _transformController,
                boundaryMargin: const EdgeInsets.all(80),
                minScale: 0.6,
                maxScale: 2.2,
                child: GestureDetector(
                  onTapUp: (details) {
                    final hit = _findClosestNode(
                        details.localPosition, const Size(340, 250));
                    if (hit != null) {
                      setState(() => _selectedNodeId = hit.id);
                    }
                  },
                  child: CustomPaint(
                    size: const Size(340, 250),
                    painter: _CitationGraphPainter(
                      graph: widget.graph,
                      selectedNodeId: _selectedNodeId,
                      colors: context.athenaColors,
                      labelStyle: context.athenaType.caption,
                      positions: _computePositions(const Size(340, 250)),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Divider(height: 1, color: context.athenaColors.borderSubtle),
          _SelectedNodeCard(
            node: selectedNode,
            isSeed: selectedNode.isSeed,
            edge: widget.graph.edges.firstWhere(
              (e) =>
                  (e.source == selectedNode.id &&
                      e.target == widget.graph.rootId) ||
                  (e.target == selectedNode.id &&
                      e.source == widget.graph.rootId),
              orElse: () => const CitationGraphEdge(source: '', target: ''),
            ),
          ),
        ],
      ),
    );
  }
}

class _CitationGraphPainter extends CustomPainter {
  _CitationGraphPainter({
    required this.graph,
    required this.selectedNodeId,
    required this.colors,
    required this.labelStyle,
    required this.positions,
  });

  final CitationGraph graph;
  final String? selectedNodeId;
  final AthenaColors colors;
  final TextStyle labelStyle;
  final Map<String, Offset> positions;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    final orbitPaint = Paint()
      ..color = colors.borderStrong.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    canvas.drawCircle(center, 78.0, orbitPaint);
    if (graph.nodes.any((n) => n.depth > 1)) {
      canvas.drawCircle(center, 120.0, orbitPaint);
    }

    for (final edge in graph.edges) {
      final p1 = positions[edge.source];
      final p2 = positions[edge.target];
      if (p1 == null || p2 == null) continue;

      final isConnectedToSelected =
          edge.source == selectedNodeId || edge.target == selectedNodeId;

      Color edgeColor;
      double strokeWidth;
      if (edge.stance == 'supports') {
        edgeColor = colors.success;
        strokeWidth = isConnectedToSelected ? 2.4 : 1.6;
      } else if (edge.stance == 'contradicts') {
        edgeColor = colors.danger;
        strokeWidth = isConnectedToSelected ? 2.4 : 1.6;
      } else if (edge.isInfluential) {
        edgeColor = colors.accent;
        strokeWidth = isConnectedToSelected ? 2.2 : 1.5;
      } else {
        edgeColor =
            isConnectedToSelected ? colors.audioIndigo : colors.textMuted;
        strokeWidth = isConnectedToSelected ? 1.8 : 1.0;
      }

      final paint = Paint()
        ..color =
            isConnectedToSelected ? edgeColor : edgeColor.withValues(alpha: 0.5)
        ..strokeWidth = strokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(p1, p2, paint);

      final mid = Offset((p1.dx + p2.dx) / 2, (p1.dy + p2.dy) / 2);
      final dotPaint = Paint()..color = edgeColor.withValues(alpha: 0.85);
      canvas.drawCircle(mid, 2.2, dotPaint);
    }

    for (final node in graph.nodes) {
      final pos = positions[node.id];
      if (pos == null) continue;

      final isSelected = node.id == selectedNodeId;
      final isSeed = node.isSeed;

      double radius;
      Color nodeColor;

      if (isSeed) {
        radius = 17.0;
        nodeColor = colors.accent;

        final glowPaint = Paint()
          ..color = colors.accent.withValues(alpha: 0.25)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5.0;
        canvas.drawCircle(pos, radius + 4.0, glowPaint);
      } else if (node.depth == 1) {
        radius = 12.0 +
            (node.citedByCount > 0
                ? (math.log(node.citedByCount + 1) * 1.1).clamp(0.0, 6.0)
                : 0.0);
        nodeColor = colors.audioIndigo;
      } else {
        radius = 10.0;
        nodeColor = colors.aiViolet;
      }

      if (isSelected) {
        final selectPaint = Paint()
          ..color = colors.textPrimary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5;
        canvas.drawCircle(pos, radius + 3.0, selectPaint);
      }

      final fillPaint = Paint()
        ..color = nodeColor
        ..style = PaintingStyle.fill;
      canvas.drawCircle(pos, radius, fillPaint);

      final borderPaint = Paint()
        ..color = colors.surfaceBase
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8;
      canvas.drawCircle(pos, radius, borderPaint);

      final labelText = isSeed
          ? 'SEED'
          : (node.year > 0
              ? '${node.year}'
              : (node.title.length > 7
                  ? '${node.title.substring(0, 6)}…'
                  : node.title));
      final textSpan = TextSpan(
        text: labelText,
        style: labelStyle.copyWith(
            color: colors.textPrimary, fontWeight: FontWeight.w600),
      );
      final textPainter = TextPainter(
        text: textSpan,
        textDirection: TextDirection.ltr,
      )..layout();
      textPainter.paint(
        canvas,
        Offset(pos.dx - (textPainter.width / 2), pos.dy + radius + 2.5),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CitationGraphPainter oldDelegate) {
    return oldDelegate.graph != graph ||
        oldDelegate.selectedNodeId != selectedNodeId ||
        oldDelegate.colors != colors;
  }
}

class _SelectedNodeCard extends StatelessWidget {
  const _SelectedNodeCard({
    required this.node,
    required this.isSeed,
    required this.edge,
  });

  final CitationGraphNode node;
  final bool isSeed;
  final CitationGraphEdge edge;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isSeed
                      ? context.athenaColors.accent.withValues(alpha: 0.2)
                      : (node.depth == 1
                          ? AthenaPalette.blue.withValues(alpha: 0.15)
                          : AthenaPalette.violet.withValues(alpha: 0.15)),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  isSeed
                      ? '★ SEED PAPER'
                      : (node.depth == 1 ? 'HOP 1 DIRECT' : 'HOP 2 EXTENDED'),
                  style: context.athenaType.caption.copyWith(
                      fontWeight: FontWeight.w800,
                      color: isSeed
                          ? context.athenaColors.accent
                          : (node.depth == 1
                              ? AthenaPalette.blueSoft
                              : AthenaPalette.violetSoft)),
                ),
              ),
              const SizedBox(width: 6),
              if (edge.stance == 'supports')
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                  decoration: BoxDecoration(
                    color: AthenaPalette.emerald.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text('✓ Supports',
                      style: context.athenaType.caption.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AthenaPalette.emerald)),
                ),
              if (edge.stance == 'contradicts')
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                  decoration: BoxDecoration(
                    color: AthenaPalette.red.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text('⚠ Contradicts',
                      style: context.athenaType.caption.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AthenaPalette.red)),
                ),
              if (edge.isInfluential)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                  decoration: BoxDecoration(
                    color: context.athenaColors.accent.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text('★ Influential',
                      style: context.athenaType.caption.copyWith(
                          fontWeight: FontWeight.bold,
                          color: context.athenaColors.accent)),
                ),
              const Spacer(),
              if (!isSeed)
                TextButton(
                  onPressed: () => context.push('/papers/${node.id}'),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Explore',
                          style: context.athenaType.caption.copyWith(
                              fontWeight: FontWeight.w700,
                              color: context.athenaType.color)),
                      const SizedBox(width: 2),
                      const Icon(Icons.arrow_forward_rounded, size: 13),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            node.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.athenaType.caption.copyWith(
                fontWeight: FontWeight.w700, color: context.athenaType.color),
          ),
          const SizedBox(height: 2),
          Text(
            '${node.venueName.isNotEmpty ? node.venueName : "arXiv"} · ${node.year > 0 ? node.year : "Recent"} · ${node.citedByCount} citations',
            style: context.athenaType.caption
                .copyWith(color: context.athenaColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: context.athenaType.caption.copyWith(
              fontWeight: FontWeight.w600,
              color: Theme.of(context).brightness == Brightness.dark
                  ? AthenaPalette.gray400
                  : AthenaPalette.slate500),
        ),
      ],
    );
  }
}
