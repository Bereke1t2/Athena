import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';

import '../theme/app_theme.dart';

/// Helper to sanitize and normalize raw AI text output, removing raw markdown
/// artefacts (hashes, unrendered asterisk markers) for plain-text presentation.
String normalizeAiText(String text) {
  var s = text;
  s = s.replaceAllMapped(RegExp(r'(^|\n)#{1,6}\s*'), (m) => m[1] ?? '');
  s = s.replaceAllMapped(RegExp(r'\*\*([^*]+)\*\*'), (m) => m[1] ?? '');
  s = s.replaceAllMapped(RegExp(r'\*([^*]+)\*'), (m) => m[1] ?? '');
  s = s.replaceAllMapped(RegExp(r'__([^_]+)__'), (m) => m[1] ?? '');
  s = s.replaceAllMapped(RegExp(r'`([^`]+)`'), (m) => m[1] ?? '');
  s = s.replaceAllMapped(
      RegExp(r'(^|\n)\s*[-*•]\s+'), (m) => '${m[1] ?? ''}• ');
  return s.trim();
}

/// Rich Markdown, Code & LaTeX Math renderer that transforms raw LLM responses
/// (headers, bullet lists, bold, italics, code spans, chunk citations, and mathematical formulas)
/// into beautiful, clean typography with high-fidelity scientific formatting.
class AiFormattedText extends StatelessWidget {
  const AiFormattedText({
    super.key,
    required this.text,
    this.baseStyle,
    this.streaming = false,
    this.isSelectable = true,
  });

  final String text;
  final TextStyle? baseStyle;
  final bool streaming;
  final bool isSelectable;

  @override
  Widget build(BuildContext context) {
    final colors = context.athenaColors;
    final t = context.athenaType;
    final defaultStyle =
        baseStyle ?? t.body.copyWith(color: colors.textPrimary);

    if (text.trim().isEmpty) {
      return streaming
          ? Text('▍', style: defaultStyle.copyWith(color: colors.accent))
          : const SizedBox.shrink();
    }

    final blocks = _parseBlocks(text);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < blocks.length; i++) ...[
          _buildBlock(context, blocks[i], defaultStyle, colors, t,
              i == blocks.length - 1 && streaming),
          if (i < blocks.length - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildBlock(
    BuildContext context,
    _AiBlock block,
    TextStyle baseStyle,
    AthenaColors colors,
    AthenaType t,
    bool isLastStreaming,
  ) {
    switch (block.type) {
      case _BlockType.header1:
        return _renderText(
          block.text,
          t.title.copyWith(color: colors.textPrimary),
          colors,
          t,
          isLastStreaming,
        );

      case _BlockType.header2:
        return _renderText(
          block.text,
          t.titleSm.copyWith(color: colors.textPrimary),
          colors,
          t,
          isLastStreaming,
        );

      case _BlockType.header3:
        return _renderText(
          block.text,
          baseStyle.copyWith(
              fontWeight: FontWeight.w700, color: colors.textPrimary),
          colors,
          t,
          isLastStreaming,
        );

      case _BlockType.bullet:
        return Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 7, right: 10),
                child: Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: colors.accent,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Expanded(
                child: _renderText(
                    block.text, baseStyle, colors, t, isLastStreaming),
              ),
            ],
          ),
        );

      case _BlockType.numbered:
        return Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 22,
                child: Text(
                  '${block.number}.',
                  style: baseStyle.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colors.accent,
                  ),
                ),
              ),
              Expanded(
                child: _renderText(
                    block.text, baseStyle, colors, t, isLastStreaming),
              ),
            ],
          ),
        );

      case _BlockType.quote:
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          decoration: BoxDecoration(
            color: colors.surfaceSunken,
            borderRadius: const BorderRadius.only(
              topRight: Radius.circular(8),
              bottomRight: Radius.circular(8),
            ),
            border: Border(
              left: BorderSide(
                color: colors.accent,
                width: 3,
              ),
            ),
          ),
          child: _renderText(
            block.text,
            baseStyle.copyWith(fontStyle: FontStyle.italic, height: 1.45),
            colors,
            t,
            isLastStreaming,
          ),
        );

      case _BlockType.displayMath:
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: colors.surfaceSunken,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: colors.borderSubtle,
              width: 1,
            ),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Math.tex(
              block.text,
              mathStyle: MathStyle.display,
              textStyle: baseStyle.copyWith(color: colors.textPrimary),
              onErrorFallback: (err) => SelectableText(
                block.text,
                style: baseStyle.copyWith(
                  fontFamily: 'monospace',
                  color: colors.textSecondary,
                ),
              ),
            ),
          ),
        );

      case _BlockType.codeBlock:
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: colors.surfaceSunken,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: colors.borderSubtle,
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (block.language != null && block.language!.isNotEmpty)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: colors.borderSubtle,
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(9)),
                  ),
                  child: Text(
                    block.language!.toUpperCase(),
                    style: t.caption.copyWith(color: colors.accent),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SelectableText(
                    block.text,
                    style: t.bodySm.copyWith(
                      fontFamily: 'monospace',
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );

      case _BlockType.paragraph:
        return _renderText(block.text, baseStyle, colors, t, isLastStreaming);
    }
  }

  Widget _renderText(String rawText, TextStyle baseStyle, AthenaColors colors,
      AthenaType t, bool isLastStreaming) {
    final spans = _parseInlineSpans(rawText, baseStyle, colors, t);
    if (isLastStreaming) {
      spans.add(
        TextSpan(
          text: '▍',
          style: baseStyle.copyWith(
            color: colors.accent,
            fontWeight: FontWeight.w900,
          ),
        ),
      );
    }

    final textSpan = TextSpan(children: spans);

    if (isSelectable) {
      return SelectableText.rich(
        textSpan,
        style: baseStyle,
      );
    }
    return Text.rich(
      textSpan,
      style: baseStyle,
    );
  }

  List<_AiBlock> _parseBlocks(String input) {
    final lines = input.split('\n');
    final blocks = <_AiBlock>[];
    final buffer = StringBuffer();

    bool inCodeBlock = false;
    String? codeBlockLang;
    final codeBlockBuffer = StringBuffer();

    bool inDisplayMath = false;
    final mathBlockBuffer = StringBuffer();

    void flushBuffer() {
      final t = buffer.toString().trim();
      if (t.isNotEmpty) {
        blocks.add(_AiBlock(_BlockType.paragraph, t));
        buffer.clear();
      }
    }

    for (final line in lines) {
      final trimmed = line.trim();

      // Handle code block fences
      if (trimmed.startsWith('```')) {
        if (inCodeBlock) {
          blocks.add(_AiBlock(
              _BlockType.codeBlock, codeBlockBuffer.toString().trimRight(),
              language: codeBlockLang));
          codeBlockBuffer.clear();
          codeBlockLang = null;
          inCodeBlock = false;
        } else {
          flushBuffer();
          inCodeBlock = true;
          codeBlockLang = trimmed.substring(3).trim();
          codeBlockBuffer.clear();
        }
        continue;
      }

      if (inCodeBlock) {
        if (codeBlockBuffer.isNotEmpty) codeBlockBuffer.write('\n');
        codeBlockBuffer.write(line);
        continue;
      }

      // Handle single-line display math: $$...$$
      if (trimmed.startsWith(r'$$') &&
          trimmed.endsWith(r'$$') &&
          trimmed.length > 2) {
        flushBuffer();
        final math = trimmed.substring(2, trimmed.length - 2).trim();
        if (math.isNotEmpty) {
          blocks.add(_AiBlock(_BlockType.displayMath, math));
        }
        continue;
      }

      // Handle multi-line display math opening: $$ or \[
      if (trimmed == r'\[' ||
          trimmed == r'$$' ||
          (trimmed.startsWith(r'$$') && !trimmed.endsWith(r'$$'))) {
        if (inDisplayMath) {
          blocks.add(_AiBlock(
              _BlockType.displayMath, mathBlockBuffer.toString().trim()));
          mathBlockBuffer.clear();
          inDisplayMath = false;
        } else {
          flushBuffer();
          inDisplayMath = true;
          final content =
              trimmed.startsWith(r'$$') ? trimmed.substring(2).trim() : '';
          mathBlockBuffer.clear();
          if (content.isNotEmpty) mathBlockBuffer.write(content);
        }
        continue;
      }

      if (inDisplayMath) {
        if (trimmed == r'\]' || trimmed.endsWith(r'$$')) {
          final content = trimmed.endsWith(r'$$')
              ? trimmed.substring(0, trimmed.length - 2).trim()
              : (trimmed == r'\]' ? '' : trimmed);
          if (content.isNotEmpty) {
            if (mathBlockBuffer.isNotEmpty) mathBlockBuffer.write(' ');
            mathBlockBuffer.write(content);
          }
          blocks.add(_AiBlock(
              _BlockType.displayMath, mathBlockBuffer.toString().trim()));
          mathBlockBuffer.clear();
          inDisplayMath = false;
        } else {
          if (mathBlockBuffer.isNotEmpty) mathBlockBuffer.write(' ');
          mathBlockBuffer.write(trimmed);
        }
        continue;
      }

      if (trimmed.isEmpty) {
        flushBuffer();
        continue;
      }

      if (trimmed.startsWith('# ')) {
        flushBuffer();
        blocks.add(_AiBlock(_BlockType.header1, trimmed.substring(2).trim()));
      } else if (trimmed.startsWith('## ')) {
        flushBuffer();
        blocks.add(_AiBlock(_BlockType.header2, trimmed.substring(3).trim()));
      } else if (trimmed.startsWith('### ')) {
        flushBuffer();
        blocks.add(_AiBlock(_BlockType.header3, trimmed.substring(4).trim()));
      } else if (RegExp(r'^[-*•]\s+').hasMatch(trimmed)) {
        flushBuffer();
        blocks.add(_AiBlock(
            _BlockType.bullet, trimmed.replaceFirst(RegExp(r'^[-*•]\s+'), '')));
      } else if (RegExp(r'^\d+\.\s+').hasMatch(trimmed)) {
        flushBuffer();
        final match = RegExp(r'^(\d+)\.\s+(.*)$').firstMatch(trimmed);
        if (match != null) {
          final num = int.tryParse(match.group(1)!) ?? 1;
          blocks
              .add(_AiBlock(_BlockType.numbered, match.group(2)!, number: num));
        } else {
          blocks.add(_AiBlock(_BlockType.paragraph, trimmed));
        }
      } else if (trimmed.startsWith('> ')) {
        flushBuffer();
        blocks.add(_AiBlock(_BlockType.quote, trimmed.substring(2).trim()));
      } else {
        if (buffer.isNotEmpty) buffer.write(' ');
        buffer.write(trimmed);
      }
    }

    if (inCodeBlock) {
      blocks.add(_AiBlock(
          _BlockType.codeBlock, codeBlockBuffer.toString().trimRight(),
          language: codeBlockLang));
    } else if (inDisplayMath) {
      blocks.add(
          _AiBlock(_BlockType.displayMath, mathBlockBuffer.toString().trim()));
    } else {
      flushBuffer();
    }

    return blocks;
  }

  List<InlineSpan> _parseInlineSpans(
      String text, TextStyle baseStyle, AthenaColors colors, AthenaType t) {
    final spans = <InlineSpan>[];
    // Regex pattern for bold, italics, inline code, chunk citations, and inline LaTeX math
    final regex = RegExp(
      r'(\*\*\*([^*]+)\*\*\*|\*\*([^*]+)\*\*|\*([^*]+)\*|`([^`]+)`|\[chunk\s+(\d+)\]|\[(\d+)\]|(?<!\\)\$(?!\s)([^\$\n]+?)(?<![\s\\])\$|\\\((.+?)\\\))',
    );
    var lastIndex = 0;

    for (final match in regex.allMatches(text)) {
      if (match.start > lastIndex) {
        spans.add(TextSpan(
          text: text.substring(lastIndex, match.start),
          style: baseStyle,
        ));
      }

      final full = match.group(0)!;
      if (full.startsWith('***') && full.endsWith('***')) {
        spans.add(TextSpan(
          text: match.group(2),
          style: baseStyle.copyWith(
            fontWeight: FontWeight.w800,
            fontStyle: FontStyle.italic,
          ),
        ));
      } else if (full.startsWith('**') && full.endsWith('**')) {
        spans.add(TextSpan(
          text: match.group(3),
          style: baseStyle.copyWith(
            fontWeight: FontWeight.w800,
            color: colors.textPrimary,
          ),
        ));
      } else if (full.startsWith('*') && full.endsWith('*')) {
        spans.add(TextSpan(
          text: match.group(4),
          style: baseStyle.copyWith(fontStyle: FontStyle.italic),
        ));
      } else if (full.startsWith('`') && full.endsWith('`')) {
        spans.add(WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              color: colors.borderSubtle,
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text(
              match.group(5)!,
              style: t.bodySm.copyWith(
                fontFamily: 'monospace',
                fontWeight: FontWeight.w600,
                color: colors.accent,
              ),
            ),
          ),
        ));
      } else if (full.startsWith('[chunk') ||
          RegExp(r'^\[\d+\]$').hasMatch(full)) {
        final chunkNum = match.group(6) ?? match.group(7) ?? '1';
        spans.add(WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              color: colors.accent.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: colors.accent.withValues(alpha: 0.6),
                width: 0.8,
              ),
            ),
            child: Text(
              '[$chunkNum]',
              style: t.caption.copyWith(color: colors.accent),
            ),
          ),
        ));
      } else if (match.group(8) != null || match.group(9) != null) {
        final mathContent = (match.group(8) ?? match.group(9) ?? '').trim();
        // Disambiguate monetary currency (e.g. $100, $5.99) from mathematical formulas
        if (RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(mathContent)) {
          spans.add(TextSpan(
            text: '\$$mathContent',
            style: baseStyle,
          ));
        } else {
          spans.add(WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Math.tex(
                mathContent,
                mathStyle: MathStyle.text,
                textStyle: baseStyle.copyWith(
                  color: colors.textPrimary,
                ),
                onErrorFallback: (err) => Text(
                  '\$$mathContent\$',
                  style: baseStyle.copyWith(
                    fontStyle: FontStyle.italic,
                    fontFamily: 'serif',
                  ),
                ),
              ),
            ),
          ));
        }
      }

      lastIndex = match.end;
    }

    if (lastIndex < text.length) {
      spans.add(TextSpan(
        text: text.substring(lastIndex),
        style: baseStyle,
      ));
    }

    return spans;
  }
}

enum _BlockType {
  paragraph,
  header1,
  header2,
  header3,
  bullet,
  numbered,
  quote,
  codeBlock,
  displayMath,
}

class _AiBlock {
  const _AiBlock(this.type, this.text, {this.number, this.language});

  final _BlockType type;
  final String text;
  final int? number;
  final String? language;
}
