import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/collection.dart';
import '../collections_notifier.dart';

Future<void> showCollaboratorsSheet(
    BuildContext context, Collection collection) {
  return showAthenaSheet<void>(
    context: context,
    title: 'Reading Group Collaborators',
    scrollable: false,
    builder: (_) => CollaboratorsSheet(collection: collection),
  );
}

class CollaboratorsSheet extends ConsumerStatefulWidget {
  const CollaboratorsSheet({
    super.key,
    required this.collection,
  });

  final Collection collection;

  @override
  ConsumerState<CollaboratorsSheet> createState() => _CollaboratorsSheetState();
}

class _CollaboratorsSheetState extends ConsumerState<CollaboratorsSheet> {
  final _userIdController = TextEditingController();
  CollectionRole _selectedRole = CollectionRole.editor;
  bool _isInviting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _userIdController.dispose();
    super.dispose();
  }

  Future<void> _handleInvite() async {
    final rawInput = _userIdController.text.trim();
    if (rawInput.isEmpty) return;

    setState(() {
      _isInviting = true;
      _errorMessage = null;
    });

    try {
      await ref
          .read(collectionCollaboratorsProvider(widget.collection.id).notifier)
          .addCollaborator(
            userId: rawInput,
            role: _selectedRole,
          );
      _userIdController.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Collaborator invited successfully'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().replaceAll('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isInviting = false;
        });
      }
    }
  }

  Future<void> _handleRemove(String userId, String email) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Collaborator'),
        content: Text('Remove $email from this collection?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('Remove',
                style: TextStyle(color: ctx.athenaColors.danger)),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        await ref
            .read(
                collectionCollaboratorsProvider(widget.collection.id).notifier)
            .removeCollaborator(userId);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to remove: $e')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    final c = context.athenaColors;
    final collaboratorsAsync =
        ref.watch(collectionCollaboratorsProvider(widget.collection.id));
    final canManage = widget.collection.userRole.canManageMembers;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.collection.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.bodySm,
              ),
            ),
            AthenaBadge(
                label: 'Your role: ${widget.collection.userRole.label}'),
          ],
        ),
        const SizedBox(height: AthenaSpace.md),
        Flexible(
          child: collaboratorsAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(AthenaSpace.xl),
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
            error: (err, _) => Padding(
              padding: const EdgeInsets.symmetric(vertical: AthenaSpace.lg),
              child: Center(
                child: Text(
                  'Failed to load collaborators: $err',
                  style: t.caption.copyWith(color: c.danger),
                ),
              ),
            ),
            data: (members) {
              if (members.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: AthenaSpace.xl),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.person_add_alt_1_outlined,
                          size: 32, color: c.textMuted),
                      const SizedBox(height: AthenaSpace.sm),
                      Text('No collaborators yet', style: t.label),
                      const SizedBox(height: AthenaSpace.xs),
                      Text(
                        canManage
                            ? 'Invite colleagues to read, annotate, and organize papers together.'
                            : 'Only collection managers can invite members.',
                        textAlign: TextAlign.center,
                        style: t.caption,
                      ),
                    ],
                  ),
                );
              }
              return ListView.separated(
                shrinkWrap: true,
                itemCount: members.length,
                separatorBuilder: (_, __) =>
                    Divider(height: 1, color: c.borderSubtle),
                itemBuilder: (context, idx) {
                  final member = members[idx];
                  final initial = member.email.isNotEmpty
                      ? member.email[0].toUpperCase()
                      : 'U';
                  return Padding(
                    padding:
                        const EdgeInsets.symmetric(vertical: AthenaSpace.sm),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: c.surfaceSunken,
                          child: Text(initial, style: t.label),
                        ),
                        const SizedBox(width: AthenaSpace.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                member.email.isNotEmpty
                                    ? member.email
                                    : member.userId,
                                style: t.label,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text('Joined ${_timeAgo(member.createdAt)}',
                                  style: t.caption),
                            ],
                          ),
                        ),
                        AthenaBadge(
                          label: member.role.label,
                          tone: member.role == CollectionRole.owner
                              ? AthenaBadgeTone.accent
                              : AthenaBadgeTone.neutral,
                        ),
                        if (canManage)
                          IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            color: c.textSecondary,
                            tooltip: 'Remove',
                            onPressed: () =>
                                _handleRemove(member.userId, member.email),
                          ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
        if (canManage) ...[
          const SizedBox(height: AthenaSpace.lg),
          Text('Invite Member', style: t.label),
          const SizedBox(height: AthenaSpace.sm),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _userIdController,
                  decoration: const InputDecoration(
                      hintText: 'User UUID or account email', isDense: true),
                ),
              ),
              const SizedBox(width: AthenaSpace.sm),
              DropdownButton<CollectionRole>(
                value: _selectedRole,
                underline: const SizedBox(),
                style: t.bodySm.copyWith(color: c.textPrimary),
                onChanged: (role) {
                  if (role != null) setState(() => _selectedRole = role);
                },
                items: const [
                  DropdownMenuItem(
                      value: CollectionRole.editor, child: Text('Editor')),
                  DropdownMenuItem(
                      value: CollectionRole.admin, child: Text('Admin')),
                  DropdownMenuItem(
                      value: CollectionRole.viewer, child: Text('Viewer')),
                ],
              ),
            ],
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: AthenaSpace.xs),
            Text(_errorMessage!, style: t.caption.copyWith(color: c.danger)),
          ],
          const SizedBox(height: AthenaSpace.md),
          AthenaButton(
            label: _isInviting ? 'Inviting...' : 'Add Collaborator',
            icon: Icons.person_add_rounded,
            loading: _isInviting,
            expand: true,
            onPressed: _isInviting ? null : _handleInvite,
          ),
        ],
      ],
    );
  }

  static String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inDays > 30) return '${(diff.inDays / 30).floor()}mo ago';
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    return 'just now';
  }
}
