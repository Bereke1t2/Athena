import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/paper.dart';

class PaperCodeDataCard extends StatelessWidget {
  const PaperCodeDataCard(
      {super.key, required this.paper, required this.onOpenUrl});

  final PaperDetail paper;
  final void Function(String url) onOpenUrl;

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    final t = context.athenaType;
    final repos = paper.codeRepositories;
    final datasets = paper.datasets;
    final hasCodeOrData = repos.isNotEmpty || datasets.isNotEmpty;

    return AthenaCard(
      key: const Key('code-artifacts-card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.code_rounded, size: 18, color: c.codeViolet),
              const SizedBox(width: AthenaSpace.sm),
              Expanded(child: Text('Code & Datasets', style: t.titleSm)),
              if (repos.isNotEmpty)
                AthenaBadge(
                  label: '${repos.length} repo${repos.length > 1 ? "s" : ""}',
                  tone: AthenaBadgeTone.code,
                ),
            ],
          ),
          const SizedBox(height: AthenaSpace.md),
          if (hasCodeOrData) ...[
            for (final repo in repos)
              _RepoTile(repo: repo, onOpenUrl: onOpenUrl),
            if (datasets.isNotEmpty) ...[
              const SizedBox(height: AthenaSpace.xs),
              Text('Datasets & benchmarks', style: t.caption),
              const SizedBox(height: AthenaSpace.sm),
              for (final ds in datasets)
                AthenaListTile(
                  title: ds.name,
                  leading:
                      Icon(Icons.dataset_rounded, size: 18, color: c.accent),
                  trailing: Icon(Icons.arrow_forward_rounded,
                      size: 18, color: c.textMuted),
                  onTap: () => onOpenUrl(ds.url),
                ),
            ],
          ] else
            Row(
              children: [
                Icon(Icons.search_rounded, size: 20, color: c.textMuted),
                const SizedBox(width: AthenaSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('No repository explicitly linked', style: t.label),
                      Text('Search GitHub for community reproductions',
                          style: t.caption),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () {
                    final query = Uri.encodeComponent(paper.title);
                    onOpenUrl(
                        'https://github.com/search?q=$query&type=repositories');
                  },
                  child: const Text('Search GitHub'),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _RepoTile extends StatelessWidget {
  const _RepoTile({required this.repo, required this.onOpenUrl});

  final CodeRepository repo;
  final void Function(String url) onOpenUrl;

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    final t = context.athenaType;
    return Padding(
      padding: const EdgeInsets.only(bottom: AthenaSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.terminal_rounded, size: 18, color: c.codeViolet),
              const SizedBox(width: AthenaSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(repo.displayName,
                        style: t.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    Text(repo.platform, style: t.caption),
                  ],
                ),
              ),
              if (repo.isOfficial)
                const AthenaBadge(
                    label: 'Official', tone: AthenaBadgeTone.openAccess),
            ],
          ),
          if ((repo.description ?? '').isNotEmpty) ...[
            const SizedBox(height: AthenaSpace.sm),
            Text(repo.description!, style: t.bodySm),
          ],
          const SizedBox(height: AthenaSpace.md),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => onOpenUrl(repo.url),
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: const Text('Open Repo'),
                ),
              ),
              const SizedBox(width: AthenaSpace.sm),
              OutlinedButton.icon(
                onPressed: () {
                  Clipboard.setData(
                      ClipboardData(text: 'git clone ${repo.url}.git'));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Clone command copied to clipboard'),
                      duration: Duration(seconds: 2),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                icon: const Icon(Icons.copy_rounded, size: 16),
                label: const Text('Clone'),
              ),
            ],
          ),
          Divider(height: AthenaSpace.xl, color: c.borderSubtle),
        ],
      ),
    );
  }
}
