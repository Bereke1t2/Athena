import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/topic.dart';

class TopicTaxonomyGraphCard extends StatelessWidget {
  const TopicTaxonomyGraphCard({super.key, required this.topic});

  final Topic topic;

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    final c = context.athenaColors;

    return Container(
      margin: const EdgeInsets.only(top: AthenaSpace.lg),
      decoration: BoxDecoration(
        color: c.surfaceSunken,
        borderRadius: AthenaRadius.lgAll,
        border: Border.all(color: c.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AthenaSpace.lg, AthenaSpace.md, AthenaSpace.lg, AthenaSpace.sm),
            child: Row(
              children: [
                Icon(Icons.account_tree_rounded,
                    size: 16, color: c.textSecondary),
                const SizedBox(width: AthenaSpace.sm),
                Text('Taxonomy Knowledge Graph', style: t.label),
                const Spacer(),
                Text(
                  '${topic.children.length + (topic.parentSlug != null ? 2 : 1)} nodes',
                  style: t.caption,
                ),
              ],
            ),
          ),
          Divider(height: 1, color: c.borderSubtle),
          SizedBox(
            height: 180,
            width: double.infinity,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(AthenaRadius.lg)),
              child: Stack(
                children: [
                  CustomPaint(
                    size: const Size(double.infinity, 180),
                    painter: _TopicTaxonomyPainter(
                      topic: topic,
                      centerColor: c.accent,
                      parentColor: c.textSecondary,
                      childColor: c.textMuted,
                      edgeColor: c.borderStrong,
                      ringColor: c.surfaceBase,
                      labelStyle: t.caption.copyWith(color: c.textPrimary),
                    ),
                  ),
                  _TopicTaxonomyOverlay(topic: topic),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopicNodeLayout {
  _TopicNodeLayout({
    required this.slug,
    required this.name,
    required this.position,
    required this.radius,
    required this.isCenter,
    required this.isParent,
  });

  final String slug;
  final String name;
  final Offset position;
  final double radius;
  final bool isCenter;
  final bool isParent;
}

List<_TopicNodeLayout> _layoutTopicNodes(Topic topic, Size size) {
  final center = Offset(size.width / 2,
      topic.parentSlug != null ? size.height * 0.52 : size.height * 0.42);
  final nodes = <_TopicNodeLayout>[];

  // Center node
  nodes.add(_TopicNodeLayout(
    slug: topic.slug,
    name: topic.name,
    position: center,
    radius: 17.0,
    isCenter: true,
    isParent: false,
  ));

  // Parent node (with fallback if topic is being retrofitted)
  final parentSlug =
      topic.parentSlug ?? (topic.isField ? null : 'computer-science');
  final parentName =
      topic.parentName ?? (topic.isField ? null : 'Computer Science');
  if (parentSlug != null) {
    nodes.add(_TopicNodeLayout(
      slug: parentSlug,
      name: parentName ?? Topic.displayNameForSlug(parentSlug),
      position: Offset(size.width / 2, 28),
      radius: 14.0,
      isCenter: false,
      isParent: true,
    ));
  }

  // Children nodes
  final children = topic.children.take(5).toList();
  if (children.isNotEmpty) {
    final yTarget =
        topic.parentSlug != null ? size.height * 0.82 : size.height * 0.78;
    final spacing =
        math.min(68.0, (size.width - 40) / math.max(children.length, 1));
    final startX = (size.width / 2) - ((children.length - 1) * spacing / 2);

    for (int i = 0; i < children.length; i++) {
      final childSlug = children[i];
      nodes.add(_TopicNodeLayout(
        slug: childSlug,
        name: Topic.displayNameForSlug(childSlug),
        position: Offset(startX + (i * spacing), yTarget),
        radius: 12.0,
        isCenter: false,
        isParent: false,
      ));
    }
  }

  return nodes;
}

class _TopicTaxonomyPainter extends CustomPainter {
  _TopicTaxonomyPainter({
    required this.topic,
    required this.centerColor,
    required this.parentColor,
    required this.childColor,
    required this.edgeColor,
    required this.ringColor,
    required this.labelStyle,
  });

  final Topic topic;
  final Color centerColor;
  final Color parentColor;
  final Color childColor;
  final Color edgeColor;
  final Color ringColor;
  final TextStyle labelStyle;

  @override
  void paint(Canvas canvas, Size size) {
    final nodes = _layoutTopicNodes(topic, size);
    final centerNode = nodes.firstWhere((n) => n.isCenter);

    final edgePaint = Paint()
      ..color = edgeColor
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    for (final node in nodes) {
      if (node.isCenter) continue;
      canvas.drawLine(centerNode.position, node.position, edgePaint);
    }

    for (final node in nodes) {
      final nodeColor = node.isCenter
          ? centerColor
          : node.isParent
              ? parentColor
              : childColor;
      if (node.isCenter) {
        canvas.drawCircle(
          node.position,
          node.radius + 3,
          Paint()
            ..color = centerColor.withValues(alpha: 0.22)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4.5,
        );
      }
      canvas.drawCircle(node.position, node.radius, Paint()..color = nodeColor);
      canvas.drawCircle(
        node.position,
        node.radius,
        Paint()
          ..color = ringColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );

      final text =
          node.name.length > 10 ? '${node.name.substring(0, 9)}…' : node.name;
      final textPainter = TextPainter(
        text: TextSpan(text: text, style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      final labelY = node.isParent
          ? node.position.dy - node.radius - textPainter.height - 1.5
          : node.position.dy + node.radius + 2.0;
      textPainter.paint(
          canvas, Offset(node.position.dx - (textPainter.width / 2), labelY));
    }
  }

  @override
  bool shouldRepaint(covariant _TopicTaxonomyPainter old) =>
      old.topic != topic ||
      old.centerColor != centerColor ||
      old.parentColor != parentColor ||
      old.childColor != childColor ||
      old.edgeColor != edgeColor ||
      old.labelStyle != labelStyle;
}

class _TopicTaxonomyOverlay extends StatelessWidget {
  const _TopicTaxonomyOverlay({required this.topic});

  final Topic topic;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        final nodes = _layoutTopicNodes(topic, size);

        return Stack(
          children: [
            for (final node in nodes)
              if (!node.isCenter)
                Positioned(
                  left: node.position.dx - 24,
                  top: node.position.dy - 24,
                  width: 48,
                  height: 48,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(24),
                      onTap: () => context.push('/topics/${node.slug}'),
                    ),
                  ),
                ),
          ],
        );
      },
    );
  }
}
