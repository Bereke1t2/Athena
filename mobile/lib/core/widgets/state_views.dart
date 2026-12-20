import 'package:flutter/material.dart';

import '../error/failure.dart';
import '../error/failure_message.dart';
import '../theme/app_theme.dart';

/// Clean editorial empty state matching the Resarc design system.
class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: context.athenaColors.borderSubtle,
                  width: 1.2,
                ),
                color: context.athenaColors.surfaceBase,
              ),
              alignment: Alignment.center,
              child: Icon(
                icon,
                size: 28,
                color: context.athenaColors.textSecondary,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: context.athenaType.titleSm.copyWith(fontWeight: FontWeight.w800, color: context.athenaColors.textPrimary),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: context.athenaType.bodySm.copyWith(height: 1.4, color: context.athenaColors.textSecondary),
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: 20),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Clean editorial error state with sanitized error messages and Resarc retry button.
class ErrorView extends StatelessWidget {
  const ErrorView({
    super.key,
    required this.failure,
    this.onRetry,
  });

  final Object failure;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final String raw = switch (failure) {
      final Failure f => f.message,
      _ => failure.toString(),
    };

    // Defensively sanitize any unformatted internal exceptions or technical debug dumps
    final String message = (raw.contains('DioException') ||
            raw.contains('SocketException') ||
            raw.contains('TypeError') ||
            raw.contains('FormatException') ||
            raw.length > 120)
        ? 'Something went wrong. Please check your connection and try again.'
        : raw;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: context.athenaColors.accent.withValues(alpha: 0.35),
                  width: 1.2,
                ),
                color: context.athenaColors.accentSubtle,
              ),
              alignment: Alignment.center,
              child: Icon(
                Icons.error_outline_rounded,
                size: 28,
                color: context.athenaColors.accent,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Unable to load content',
              textAlign: TextAlign.center,
              style: context.athenaType.titleSm.copyWith(fontWeight: FontWeight.w800, color: context.athenaColors.textPrimary),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: context.athenaType.bodySm.copyWith(height: 1.4, color: context.athenaColors.textSecondary),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 20),
              FilledButton(
                onPressed: onRetry,
                style: FilledButton.styleFrom(
                  elevation: 0,
                  backgroundColor: context.athenaColors.accent,
                  foregroundColor: context.athenaColors.surfaceBase,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                  textStyle: context.athenaType.bodySm.copyWith(fontWeight: FontWeight.w800, color: context.athenaType.color),
                ),
                child: const Text('Try Again'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
