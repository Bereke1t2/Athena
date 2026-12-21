import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/prefs/saved_papers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/athena_branding.dart';
import '../../../core/widgets/athena_top_bar.dart';
import '../../../core/widgets/dot_grid_background.dart';
import '../../../core/widgets/ui/ui.dart';
import 'auth_notifier.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final notifier = ref.read(authNotifierProvider.notifier);
    final ok = await notifier.login(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );

    if (ok && mounted) {
      unawaited(ref.read(savedPapersProvider.notifier).syncWithServer());
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Welcome back to Athena!')),
      );
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/');
      }
    }
  }

  void _showForgotPasswordDialog() {
    final resetEmailController =
        TextEditingController(text: _emailController.text);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: const Text('Reset Password'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Enter your email address to receive password reset instructions.',
                style: context.athenaType.bodySm
                    .copyWith(color: context.athenaType.color),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: resetEmailController,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: 'Email address',
                  border: OutlineInputBorder(borderRadius: AthenaRadius.mdAll),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final email = resetEmailController.text.trim();
              if (email.isEmpty) return;
              Navigator.of(ctx).pop();
              final msg = await ref
                  .read(authNotifierProvider.notifier)
                  .forgotPassword(email);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(msg ?? 'Password reset request dispatched.'),
                    backgroundColor: context.athenaColors.success,
                  ),
                );
              }
            },
            child: const Text('Send Reset Link'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);

    return Scaffold(
      backgroundColor: context.athenaColors.canvas,
      appBar: const AthenaTopBar(
        title: 'Sign In',
      ),
      body: DotGridBackground(
        showDots: true,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 12),
                  Center(
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: context.athenaColors.surfaceBase,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: context.athenaColors.borderSubtle,
                          width: 1.2,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: const AthenaArcEmblem(size: 32),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Access your research library',
                    textAlign: TextAlign.center,
                    style: context.athenaType.title,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Sync your bookmarks, followed topics, reading progress, and custom digests across all devices.',
                    textAlign: TextAlign.center,
                    style: context.athenaType.bodySm.copyWith(
                        color: context.athenaColors.textSecondary, height: 1.4),
                  ),
                  const SizedBox(height: 28),

                  if (authState.errorMessage != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color:
                            context.athenaColors.danger.withValues(alpha: 0.12),
                        borderRadius: AthenaRadius.mdAll,
                        border: Border.all(
                            color: context.athenaColors.danger
                                .withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.error_outline_rounded,
                              size: 18, color: context.athenaColors.danger),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              authState.errorMessage!,
                              style: context.athenaType.caption.copyWith(
                                  color: context.athenaColors.danger,
                                  fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Email
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    autocorrect: false,
                    decoration: InputDecoration(
                      labelText: 'Email address',
                      hintText: 'researcher@university.edu',
                      prefixIcon: const Icon(Icons.email_outlined, size: 20),
                      border:
                          OutlineInputBorder(borderRadius: AthenaRadius.mdAll),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Please enter your email';
                      }
                      if (!v.contains('@') || !v.contains('.')) {
                        return 'Please enter a valid email address';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Password
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon:
                          const Icon(Icons.lock_outline_rounded, size: 20),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          size: 20,
                        ),
                        onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword),
                      ),
                      border:
                          OutlineInputBorder(borderRadius: AthenaRadius.mdAll),
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) {
                        return 'Please enter your password';
                      }
                      return null;
                    },
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _showForgotPasswordDialog,
                      child: Text(
                        'Forgot password?',
                        style: context.athenaType.caption.copyWith(
                            fontWeight: FontWeight.w600,
                            color: context.athenaType.color),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  AthenaButton(
                    label: 'Sign In',
                    expand: true,
                    loading: authState.isLoading,
                    onPressed: authState.isLoading ? null : _submit,
                  ),
                  const SizedBox(height: 18),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "Don't have an account?",
                        style: context.athenaType.bodySm.copyWith(
                            color: context.athenaColors.textSecondary),
                      ),
                      TextButton(
                        onPressed: () => context.pushReplacement('/register'),
                        child: Text(
                          'Create Account',
                          style: context.athenaType.bodySm.copyWith(
                              fontWeight: FontWeight.w800,
                              color: context.athenaColors.accent),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
