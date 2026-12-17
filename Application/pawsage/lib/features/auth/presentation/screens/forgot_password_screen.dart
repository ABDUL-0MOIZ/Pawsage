import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_botton.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/error_banner.dart';
import '../providers/auth_controller.dart';
import '../widgets/auth_scaffold.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();

  AppException? _error;
  String? _sentTo;
  int _cooldown = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _cooldown = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _cooldown--);
      if (_cooldown <= 0) timer.cancel();
    });
  }

  // resendTo diya ho to form validate nahi hota (form screen par hai hi nahi)
  Future<void> _send([String? resendTo]) async {
    FocusScope.of(context).unfocus();
    if (_error != null) setState(() => _error = null);
    if (resendTo == null && !_formKey.currentState!.validate()) return;

    final email = resendTo ?? _email.text.trim();
    await ref.read(authControllerProvider.notifier).sendPasswordReset(email);
    if (!mounted) return;
    if (ref.read(authControllerProvider).hasError) return;

    setState(() => _sentTo = email);
    _startCooldown();
  }

  void _backToSignIn() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(RouteNames.signIn);
    }
  }

  Widget _heroIcon() => Center(
    child: CircleAvatar(
      radius: 44,
      backgroundColor: AppColors.primarySoft,
      child: CircleAvatar(
        radius: 30,
        backgroundColor: AppColors.primary,
        child: const Icon(
          Icons.mark_email_read_outlined,
          color: Colors.white,
          size: 30,
        ),
      ),
    ),
  );

  Widget _banner() => AnimatedSize(
    duration: const Duration(milliseconds: 250),
    curve: Curves.easeOut,
    alignment: Alignment.topCenter,
    child: _error == null
        ? const SizedBox(width: double.infinity)
        : Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 12),
      child: ErrorBanner.fromException(
        _error!,
        onClose: () => setState(() => _error = null),
      ),
    ),
  );

  Widget _form(ThemeData theme, bool loading) => Form(
    key: _formKey,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _heroIcon(),
        const SizedBox(height: 20),
        Text(
          'Reset Password',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineMedium,
        ),
        const SizedBox(height: 8),
        Text(
          'Enter the email associated with your Pawsage account and we '
              'will send you a verification link.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 24),
        AppTextField(
          label: 'Email Address',
          hint: 'name@example.com',
          controller: _email,
          prefixIcon: Icons.mail_outline,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.email],
          enabled: !loading,
          labelTrailing: const Text(
            'Required',
            style: TextStyle(color: AppColors.textHint, fontSize: 12.5),
          ),
          suffix: _email.text.isEmpty
              ? null
              : IconButton(
            tooltip: 'Clear email',
            icon: const Icon(
              Icons.cancel_outlined,
              color: AppColors.textSecondary,
            ),
            onPressed: () => setState(_email.clear),
          ),
          onChanged: (_) => setState(() {}),
          validator: Validators.email,
        ),
        const SizedBox(height: 20),
        _banner(),
        AppButton(
          label: 'Send Reset Link',
          icon: Icons.send_rounded,
          onPressed: _send,
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: loading ? null : _backToSignIn,
          icon: const Icon(Icons.arrow_back, size: 18),
          label: const Text('Return to Sign In'),
        ),
      ],
    ),
  );

  Widget _sent(ThemeData theme, bool loading) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _heroIcon(),
      const SizedBox(height: 20),
      Text(
        'Check your email',
        textAlign: TextAlign.center,
        style: theme.textTheme.headlineMedium,
      ),
      const SizedBox(height: 8),
      Text(
        'If an account exists for $_sentTo, we have sent a link to reset '
            'your password. Open it on this phone. Check your spam folder too.',
        textAlign: TextAlign.center,
        style: theme.textTheme.bodyMedium,
      ),
      const SizedBox(height: 24),
      _banner(),
      OutlinedButton(
        onPressed: (_cooldown > 0 || loading) ? null : () => _send(_sentTo),
        child: Text(
          _cooldown > 0 ? 'Resend link in ${_cooldown}s' : 'Resend link',
        ),
      ),
      const SizedBox(height: 8),
      TextButton.icon(
        onPressed: loading ? null : _backToSignIn,
        icon: const Icon(Icons.arrow_back, size: 18),
        label: const Text('Return to Sign In'),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final loading = ref.watch(authControllerProvider).isLoading;
    ref.listen(authControllerProvider, (_, next) {
      if (next.hasError) {
        setState(() => _error = AppException.from(next.error!));
      }
    });
    final theme = Theme.of(context);

    return AuthScaffold(
      isLoading: loading,
      loadingMessage: 'Sending reset link...',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              TextButton.icon(
                onPressed: loading ? null : _backToSignIn,
                icon: const Icon(Icons.arrow_back, size: 18),
                label: const Text('Sign In'),
              ),
              const Spacer(),
              const Icon(Icons.pets, size: 16, color: AppColors.textHint),
              const SizedBox(width: 6),
              const Text(
                'PAWSAGE',
                style: TextStyle(
                  color: AppColors.textHint,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: _sentTo == null
                ? KeyedSubtree(
              key: const ValueKey('form'),
              child: _form(theme, loading),
            )
                : KeyedSubtree(
              key: const ValueKey('sent'),
              child: _sent(theme, loading),
            ),
          ),
        ],
      ),
    );
  }
}
