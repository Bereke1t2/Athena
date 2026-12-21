import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/prefs/user_preferences.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ui/ui.dart';
import '../../feed/domain/feed.dart';
import '../../feed/presentation/feed_notifier.dart';
import '../domain/ai_models.dart';
import 'chat/chat_empty_state.dart';
import 'chat/chat_grounding_banner.dart';
import 'chat/chat_input_bar.dart';
import 'chat/chat_message_bubble.dart';
import 'chat/chat_top_bar.dart';
import 'chat/paper_selector_sheet.dart';
import 'chat_notifier.dart';

/// Resarc Conversational Research Assistant Screen.
/// Grounded streaming AI conversation with the technical dot-grid canvas,
/// hero exploration state, and editorial citations.
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({
    super.key,
    this.paperId,
    this.paperTitle,
    this.collectionId,
    this.collectionTitle,
    this.initialQuery,
  });

  final String? paperId;
  final String? paperTitle;
  final String? collectionId;
  final String? collectionTitle;
  final String? initialQuery;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  String? _overridePaperId;
  String? _overridePaperTitle;

  bool get _isCollectionChat =>
      widget.collectionId != null && widget.collectionId!.isNotEmpty;

  @override
  void initState() {
    super.initState();
    if (widget.initialQuery != null && widget.initialQuery!.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handleSend(widget.initialQuery!);
      });
    }
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  String _resolveActivePaperId() {
    if (_overridePaperId != null && _overridePaperId!.isNotEmpty) {
      return _overridePaperId!;
    }
    if (widget.paperId != null && widget.paperId!.isNotEmpty) {
      return widget.paperId!;
    }
    final feedAsync = ref.watch(feedNotifierProvider(FeedSection.latest));
    final firstItem = feedAsync.valueOrNull?.items.firstOrNull;
    if (firstItem != null && firstItem.paper.id.isNotEmpty) {
      return firstItem.paper.id;
    }
    return '';
  }

  String _resolveActivePaperTitle() {
    if (_overridePaperTitle != null && _overridePaperTitle!.isNotEmpty) {
      return _overridePaperTitle!;
    }
    if (widget.paperTitle != null && widget.paperTitle!.isNotEmpty) {
      return widget.paperTitle!;
    }
    final feedAsync = ref.watch(feedNotifierProvider(FeedSection.latest));
    final firstItem = feedAsync.valueOrNull?.items.firstOrNull;
    if (firstItem != null && firstItem.paper.title.isNotEmpty) {
      return firstItem.paper.title;
    }
    return '';
  }

  String _resolveActiveTitle() {
    if (_isCollectionChat) {
      return widget.collectionTitle?.isNotEmpty == true
          ? widget.collectionTitle!
          : 'Research Collection';
    }
    return _resolveActivePaperTitle();
  }

  void _handleSend([String? explicitText]) {
    final text = (explicitText ?? _input.text).trim();
    if (text.isEmpty) return;

    if (_isCollectionChat) {
      _input.clear();
      ref
          .read(collectionChatThreadProvider(widget.collectionId!).notifier)
          .send(text);
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToEnd());
      return;
    }

    final activePaperId = _resolveActivePaperId();
    if (activePaperId.isEmpty) {
      _showPaperSelectorModal(context);
      return;
    }

    _input.clear();
    ref.read(chatThreadProvider(activePaperId).notifier).send(text);
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToEnd());
  }

  void _scrollToEnd() {
    if (!_scroll.hasClients) return;
    _scroll.animateTo(
      _scroll.position.maxScrollExtent + 280,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _newSession(String activePaperId) async {
    if (_isCollectionChat) {
      await ref
          .read(collectionChatThreadProvider(widget.collectionId!).notifier)
          .reset();
    } else if (activePaperId.isNotEmpty) {
      await UserPreferences.instance.setChatSessionId(activePaperId, '');
      ref.invalidate(chatThreadProvider(activePaperId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final activePaperId = _resolveActivePaperId();
    final activeTitle = _resolveActiveTitle();
    final state = _isCollectionChat
        ? ref.watch(collectionChatThreadProvider(widget.collectionId!))
        : (activePaperId.isNotEmpty
            ? ref.watch(chatThreadProvider(activePaperId))
            : const ChatThreadState());

    return AthenaScaffold(
      appBar: ChatTopBar(onNewSession: () => _newSession(activePaperId)),
      body: Column(
        children: [
          ChatGroundingBanner(
            title: activeTitle,
            isCollection: _isCollectionChat,
            onSwitch: _isCollectionChat
                ? null
                : () => _showPaperSelectorModal(context),
          ),
          Expanded(
            child: state.messages.isEmpty && state.streaming.isEmpty
                ? ChatEmptyState(
                    isCollection: _isCollectionChat,
                    targetTitle: activeTitle,
                    onPrompt: _handleSend,
                  )
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.symmetric(
                        horizontal: AthenaSpace.lg, vertical: AthenaSpace.md),
                    itemCount: state.messages.length +
                        (state.streaming.isNotEmpty ? 1 : 0),
                    itemBuilder: (context, i) {
                      if (i == state.messages.length) {
                        return ChatMessageBubble(
                          message: ChatMessage(
                            id: 'streaming',
                            role: 'assistant',
                            content: state.streaming,
                          ),
                          streaming: true,
                        );
                      }
                      return ChatMessageBubble(message: state.messages[i]);
                    },
                  ),
          ),
          ChatInputBar(
            controller: _input,
            sending: state.sending,
            onSend: _handleSend,
          ),
        ],
      ),
    );
  }

  void _showPaperSelectorModal(BuildContext context) {
    final currentActiveId = _resolveActivePaperId();
    showAthenaSheet<void>(
      context: context,
      title: 'GROUNDING PAPER',
      scrollable: false,
      builder: (sheetContext) => PaperSelectorSheet(
        currentActiveId: currentActiveId,
        onSelect: (id, title) {
          setState(() {
            _overridePaperId = id;
            _overridePaperTitle = title;
          });
          Navigator.of(sheetContext).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Grounding switched to: $title',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 2),
            ),
          );
        },
      ),
    );
  }
}
