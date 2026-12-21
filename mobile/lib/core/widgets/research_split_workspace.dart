import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/ai/domain/ai_models.dart';
import '../../features/ai/presentation/chat_notifier.dart';
import '../../features/annotations/domain/annotation.dart';
import '../../features/annotations/presentation/annotations_notifier.dart';
import '../../features/annotations/presentation/widgets/add_annotation_dialog.dart';
import '../theme/app_theme.dart';
import 'ai_formatted_text.dart';

/// Screen width breakpoint for switching to the productivity two-pane split workspace.
const double kDesktopSplitBreakpoint = 1024.0;

enum ResearchSidebarTab {
  chat,
  annotations,
}

/// Adaptive split-screen workspace for Desktop, Tablet, and Web viewports (>= 1024px).
/// - Left pane (60% width): Reader or Paper Detail document viewer.
/// - Right pane (40% width): Grounded AI conversational assistant & annotations inspector.
/// Automatically degrades to standard single-pane layout on screens below 1024px.
class ResearchSplitWorkspace extends ConsumerStatefulWidget {
  const ResearchSplitWorkspace({
    super.key,
    required this.paperId,
    required this.paperTitle,
    required this.mainPane,
    this.initialTab = ResearchSidebarTab.chat,
    this.canCollapse = true,
  });

  final String paperId;
  final String paperTitle;
  final Widget mainPane;
  final ResearchSidebarTab initialTab;
  final bool canCollapse;

  @override
  ConsumerState<ResearchSplitWorkspace> createState() =>
      _ResearchSplitWorkspaceState();
}

class _ResearchSplitWorkspaceState
    extends ConsumerState<ResearchSplitWorkspace> {
  late ResearchSidebarTab _activeTab;
  bool _isSidebarVisible = true;
  AnnotationColor? _selectedColorFilter;
  final _chatInputController = TextEditingController();
  final _chatScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _activeTab = widget.initialTab;
  }

  @override
  void dispose() {
    _chatInputController.dispose();
    _chatScrollController.dispose();
    super.dispose();
  }

  void _sendChatPrompt(String query) {
    final text = query.trim();
    if (text.isEmpty) return;
    _chatInputController.clear();
    ref.read(chatThreadProvider(widget.paperId).notifier).send(text);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_chatScrollController.hasClients) {
        _chatScrollController.animateTo(
          _chatScrollController.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _askAiAboutAnnotation(Annotation annotation) {
    setState(() {
      _activeTab = ResearchSidebarTab.chat;
      _isSidebarVisible = true;
    });
    final prompt =
        'Explain this highlighted passage in detail: "${annotation.selectedText}". '
        '${annotation.note.isNotEmpty ? "Context note: ${annotation.note}" : ""}';
    _sendChatPrompt(prompt);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = MediaQuery.sizeOf(context).width;
        final isDesktopWorkspace = screenWidth >= kDesktopSplitBreakpoint;

        // Narrow / mobile viewport: direct single-pane document
        if (!isDesktopWorkspace) {
          return widget.mainPane;
        }


        return Row(
          children: [
            // Left Pane (60% reading / main document content)
            Expanded(
              flex: 6,
              child: widget.mainPane,
            ),

            // Vertical Border Divider
            VerticalDivider(
              width: 1,
              thickness: 1,
              color: context.athenaColors.borderSubtle,
            ),

            // Right Pane (40% productivity workbench)
            if (_isSidebarVisible)
              Expanded(
                flex: 4,
                child: _buildProductivitySidebar(context),
              )
            else if (widget.canCollapse)
              _buildCollapsedRail(context),
          ],
        );
      },
    );
  }

  Widget _buildCollapsedRail(BuildContext context) {
    final annotationsAsync = ref.watch(paperAnnotationsProvider(widget.paperId));
    final count = annotationsAsync.valueOrNull?.length ?? 0;

    return Material(
      color: context.athenaColors.surfaceSunken,
      child: Container(
        width: 48,
        decoration: BoxDecoration(
          border: Border(
            left: BorderSide(
              color: context.athenaColors.borderSubtle,
            ),
          ),
        ),
        child: Column(
          children: [
            const SizedBox(height: 12),
            IconButton(
              icon: const Icon(Icons.chevron_left_rounded),
              tooltip: 'Expand Productivity Sidebar',
              onPressed: () {
                setState(() {
                  _isSidebarVisible = true;
                });
              },
            ),
            const Divider(height: 20),
            IconButton(
              icon: Icon(Icons.auto_awesome, color: context.athenaColors.accent, size: 20),
              tooltip: 'Open AI Assistant',
              onPressed: () {
                setState(() {
                  _isSidebarVisible = true;
                  _activeTab = ResearchSidebarTab.chat;
                });
              },
            ),
            const SizedBox(height: 8),
            Stack(
              clipBehavior: Clip.none,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit_note_rounded, size: 22),
                  tooltip: 'Open Annotations',
                  onPressed: () {
                    setState(() {
                      _isSidebarVisible = true;
                      _activeTab = ResearchSidebarTab.annotations;
                    });
                  },
                ),
                if (count > 0)
                  Positioned(
                    right: 4,
                    top: 4,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: context.athenaColors.accent,
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                      child: Center(
                        child: Text(
                          '$count',
                          style: context.athenaType.caption.copyWith(fontWeight: FontWeight.w800, color: Colors.white),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSidebarHeader(BuildContext context) {
    final annotationsAsync = ref.watch(paperAnnotationsProvider(widget.paperId));
    final count = annotationsAsync.valueOrNull?.length ?? 0;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: BoxDecoration(
        color: context.athenaColors.surfaceSunken,
        border: Border(
          bottom: BorderSide(
            color: context.athenaColors.borderSubtle,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  // Tab 1: AI Chat Chip
                  InkWell(
                    onTap: () {
                      setState(() {
                        _activeTab = ResearchSidebarTab.chat;
                      });
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: _activeTab == ResearchSidebarTab.chat
                            ? context.athenaColors.accent.withValues(alpha: 0.15)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.auto_awesome,
                            size: 15,
                            color: _activeTab == ResearchSidebarTab.chat
                                ? context.athenaColors.accent
                                : (context.athenaColors.textSecondary),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'AI Assistant',
                            style: context.athenaType.caption.copyWith(fontWeight: FontWeight.w800, color: _activeTab == ResearchSidebarTab.chat
                                  ? context.athenaColors.accent
                                  : (context.athenaColors.textSecondary)),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),

                  // Tab 2: Annotations Chip
                  InkWell(
                    onTap: () {
                      setState(() {
                        _activeTab = ResearchSidebarTab.annotations;
                      });
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: _activeTab == ResearchSidebarTab.annotations
                            ? context.athenaColors.accent.withValues(alpha: 0.15)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.edit_note_rounded,
                            size: 16,
                            color: _activeTab == ResearchSidebarTab.annotations
                                ? context.athenaColors.accent
                                : (context.athenaColors.textSecondary),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'Notes & Highlights ($count)',
                            style: context.athenaType.caption.copyWith(fontWeight: FontWeight.w800, color: _activeTab == ResearchSidebarTab.annotations
                                  ? context.athenaColors.accent
                                  : (context.athenaColors.textSecondary)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (widget.canCollapse) ...[
            const SizedBox(width: 4),
            IconButton(
              icon: const Icon(Icons.chevron_right_rounded, size: 20),
              tooltip: 'Collapse sidebar',
              visualDensity: VisualDensity.compact,
              onPressed: () {
                setState(() {
                  _isSidebarVisible = false;
                });
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildProductivitySidebar(BuildContext context) {
    return Material(
      color: context.athenaColors.surfaceBase,
      child: Column(
        children: [
          _buildSidebarHeader(context),
          Expanded(
            child: _activeTab == ResearchSidebarTab.chat
                ? _buildChatPane(context)
                : _buildAnnotationsPane(context),
          ),
        ],
      ),
    );
  }

  Widget _buildChatPane(BuildContext context) {
    final chatState = ref.watch(chatThreadProvider(widget.paperId));

    return Column(
      children: [
        // Messages list
        Expanded(
          child: chatState.messages.isEmpty && chatState.streaming.isEmpty
              ? _buildChatEmptyState()
              : ListView.builder(
                  controller: _chatScrollController,
                  padding: const EdgeInsets.all(14),
                  itemCount: chatState.messages.length + (chatState.streaming.isNotEmpty ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index < chatState.messages.length) {
                      final msg = chatState.messages[index];
                      return _buildMessageBubble(msg);
                    } else {
                      return _buildStreamingBubble(chatState.streaming);
                    }
                  },
                ),
        ),

        // Quick suggested prompt chips
        Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _buildPromptChip('Synthesize breakthrough'),
              _buildPromptChip('Key methodology'),
              _buildPromptChip('Limitations & caveats'),
            ],
          ),
        ),

        // Chat Input Bar
        Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          decoration: BoxDecoration(
            color: context.athenaColors.surfaceBase,
            border: Border(
              top: BorderSide(
                color: context.athenaColors.borderSubtle,
              ),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _chatInputController,
                  onSubmitted: _sendChatPrompt,
                  decoration: InputDecoration(
                    hintText: 'Ask AI grounded on this paper...',
                    hintStyle: context.athenaType.caption.copyWith(color: context.athenaColors.textMuted),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                        color: context.athenaColors.borderStrong,
                      ),
                    ),
                  ),
                  style: context.athenaType.bodySm.copyWith(color: context.athenaType.color),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                style: IconButton.styleFrom(
                  backgroundColor: context.athenaColors.accent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                icon: chatState.sending
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.arrow_upward_rounded, size: 18),
                onPressed: chatState.sending
                    ? null
                    : () => _sendChatPrompt(_chatInputController.text),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildChatEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.athenaColors.accent.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.auto_awesome, size: 28, color: context.athenaColors.accent),
            ),
            const SizedBox(height: 12),
            Text(
              'Grounded Research Assistant',
              style: context.athenaType.body.copyWith(fontWeight: FontWeight.w800, color: context.athenaColors.textPrimary),
            ),
            const SizedBox(height: 6),
            Text(
              'Ask deep questions grounded strictly in the full text and methodology of "${widget.paperTitle}".',
              textAlign: TextAlign.center,
              style: context.athenaType.caption.copyWith(color: context.athenaColors.textSecondary, height: 1.35),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPromptChip(String prompt) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ActionChip(
        label: Text(prompt, style: context.athenaType.caption.copyWith(fontWeight: FontWeight.w600, color: context.athenaType.color)),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        visualDensity: VisualDensity.compact,
        backgroundColor: context.athenaColors.surfaceSunken,
        side: BorderSide(
          color: context.athenaColors.borderSubtle,
        ),
        onPressed: () => _sendChatPrompt(prompt),
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage message) {
    final isUser = message.role == 'user';
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        constraints: const BoxConstraints(maxWidth: 380),
        decoration: BoxDecoration(
          color: isUser
              ? context.athenaColors.accent
              : (context.athenaColors.surfaceSunken),
          borderRadius: BorderRadius.circular(12),
        ),
        child: isUser
            ? Text(
                message.content,
                style: context.athenaType.caption.copyWith(fontWeight: FontWeight.w600, color: Colors.white),
              )
            : AiFormattedText(
                text: message.content,
                baseStyle: context.athenaType.caption.copyWith(height: 1.4, color: context.athenaColors.textPrimary),
              ),
      ),
    );
  }

  Widget _buildStreamingBubble(String text) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: context.athenaColors.surfaceSunken,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AiFormattedText(
              text: text,
              baseStyle: context.athenaType.caption.copyWith(height: 1.4, color: context.athenaColors.textPrimary),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 8,
                  height: 8,
                  child: CircularProgressIndicator(strokeWidth: 1.5, color: context.athenaColors.accent),
                ),
                const SizedBox(width: 6),
                Text(
                  'Synthesizing...',
                  style: context.athenaType.caption.copyWith(fontWeight: FontWeight.w700, color: context.athenaColors.textSecondary),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnnotationsPane(BuildContext context) {
    final annotationsAsync = ref.watch(paperAnnotationsProvider(widget.paperId));

    return annotationsAsync.when(
      loading: () => Center(child: CircularProgressIndicator(color: context.athenaColors.accent)),
      error: (err, _) => Center(child: Text('Failed to load notes: $err')),
      data: (items) {
        final filtered = _selectedColorFilter == null
            ? items
            : items.where((a) => a.color == _selectedColorFilter).toList();

        return Column(
          children: [
            // Filter Bar & Add Note Button
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: context.athenaColors.borderSubtle,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          ChoiceChip(
                            label: Text('All', style: context.athenaType.caption.copyWith(color: context.athenaType.color)),
                            selected: _selectedColorFilter == null,
                            visualDensity: VisualDensity.compact,
                            onSelected: (_) {
                              setState(() {
                                _selectedColorFilter = null;
                              });
                            },
                          ),
                          const SizedBox(width: 4),
                          for (final c in AnnotationColor.values)
                            Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: ChoiceChip(
                                avatar: CircleAvatar(backgroundColor: Color(c.colorHex), radius: 5),
                                label: Text(c.code, style: context.athenaType.caption.copyWith(color: context.athenaType.color)),
                                selected: _selectedColorFilter == c,
                                visualDensity: VisualDensity.compact,
                                onSelected: (selected) {
                                  setState(() {
                                    _selectedColorFilter = selected ? c : null;
                                  });
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: context.athenaColors.accent,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      visualDensity: VisualDensity.compact,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    icon: const Icon(Icons.add, size: 14),
                    label: Text('Note', style: context.athenaType.caption.copyWith(fontWeight: FontWeight.w700, color: context.athenaType.color)),
                    onPressed: () async {
                      final res = await showDialog<Map<String, dynamic>>(
                        context: context,
                        builder: (ctx) => AddAnnotationDialog(
                          paperId: widget.paperId,
                          selectedText: 'Custom margin note on ${widget.paperTitle}',
                          pageNumber: 1,
                        ),
                      );
                      if (res != null) {
                        final note = res['note'] as String? ?? '';
                        final color = res['color'] as AnnotationColor? ?? AnnotationColor.yellow;
                        await ref.read(paperAnnotationsProvider(widget.paperId).notifier).createAnnotation(
                              selectedText: 'Margin note: ${note.isNotEmpty ? note : "Key takeaway"}',
                              note: note,
                              color: color,
                              pageNumber: 1,
                            );
                      }
                    },
                  ),
                ],
              ),
            ),

            // Annotations List
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'No highlights or margin notes yet.\nHighlight any text in the reader to pin insights here.',
                          textAlign: TextAlign.center,
                          style: context.athenaType.caption.copyWith(color: context.athenaColors.textSecondary),
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final a = filtered[index];
                        return _buildAnnotationCard(context, a);
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildAnnotationCard(BuildContext context, Annotation a) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: context.athenaColors.surfaceSunken,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: context.athenaColors.borderSubtle,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: Color(a.color.colorHex), shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(
                'Page ${a.pageNumber}',
                style: context.athenaType.caption.copyWith(fontWeight: FontWeight.w700, color: context.athenaColors.textSecondary),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded, size: 15),
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                tooltip: 'Delete annotation',
                onPressed: () {
                  ref.read(paperAnnotationsProvider(widget.paperId).notifier).deleteAnnotation(a.id);
                },
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '"${a.selectedText}"',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: context.athenaType.caption.copyWith(fontStyle: FontStyle.italic, height: 1.3, color: context.athenaColors.textSecondary),
          ),
          if (a.note.isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Color(a.color.tintHex),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                a.note,
                style: context.athenaType.caption.copyWith(fontWeight: FontWeight.w600, color: context.athenaColors.textPrimary),
              ),
            ),
          ],
          const SizedBox(height: 8),
          InkWell(
            onTap: () => _askAiAboutAnnotation(a),
            borderRadius: BorderRadius.circular(6),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.auto_awesome, size: 13, color: context.athenaColors.accent),
                  const SizedBox(width: 4),
                  Text(
                    'Ask AI about this',
                    style: context.athenaType.caption.copyWith(fontWeight: FontWeight.w700, color: context.athenaColors.accent),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
