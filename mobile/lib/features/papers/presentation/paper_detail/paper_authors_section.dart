import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../follows/presentation/follows_notifier.dart';
import '../../domain/paper.dart';

const _nilUuid = '00000000-0000-0000-0000-000000000000';

bool _hasProfile(AuthorLine a) => a.id.isNotEmpty && a.id != _nilUuid;

class PaperAuthorsSection extends StatelessWidget {
  const PaperAuthorsSection({super.key, required this.paper});

  final PaperDetail paper;

  @override
  Widget build(BuildContext context) {
    if (paper.authors.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Authors'),
        Wrap(
          spacing: AthenaSpace.sm,
          runSpacing: AthenaSpace.sm,
          children: [
            for (final a in paper.authors)
              AthenaChip(
                label: a.name,
                icon: Icons.person_outline_rounded,
                onTap: () => showAuthorSheet(context, a),
              ),
          ],
        ),
      ],
    );
  }
}

void showAuthorSheet(BuildContext context, AuthorLine author) {
  showAthenaSheet<void>(
    context: context,
    title: author.name,
    builder: (ctx) => _AuthorSheetBody(author: author, parentContext: context),
  );
}

class _AuthorSheetBody extends ConsumerWidget {
  const _AuthorSheetBody({required this.author, required this.parentContext});

  final AuthorLine author;
  final BuildContext parentContext;

  void _openProfile(BuildContext sheetContext) {
    Navigator.pop(sheetContext);
    if (_hasProfile(author)) {
      parentContext.push(
          '/authors/${author.id}?name=${Uri.encodeComponent(author.name)}');
    } else {
      parentContext.push('/search?q=${Uri.encodeComponent(author.name)}');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.athenaType;
    final following =
        ref.watch(followsNotifierProvider).isAuthorFollowed(author.id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (author.affiliations.isNotEmpty)
          Text(author.affiliations.join(' · '), style: t.bodySm),
        if (author.orcid != null && author.orcid!.isNotEmpty)
          Text('ORCID: ${author.orcid}', style: t.caption),
        const SizedBox(height: AthenaSpace.lg),
        Row(
          children: [
            Expanded(
              child: AthenaButton(
                label: 'View Profile',
                icon: Icons.person_outline_rounded,
                variant: AthenaButtonVariant.secondary,
                onPressed: () => _openProfile(context),
              ),
            ),
            const SizedBox(width: AthenaSpace.md),
            Expanded(
              child: AthenaButton(
                label: following ? 'Following' : 'Follow',
                icon: following ? Icons.check_rounded : Icons.add_rounded,
                variant: following
                    ? AthenaButtonVariant.secondary
                    : AthenaButtonVariant.primary,
                onPressed: () => ref
                    .read(followsNotifierProvider.notifier)
                    .toggleAuthorFollow(author.id, author.name),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
