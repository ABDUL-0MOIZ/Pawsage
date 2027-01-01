import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pawsage/features/auth/presentation/screens/password_requirements.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_botton.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/error_banner.dart';
import '../providers/auth_controller.dart';
import '../providers/auth_providers.dart';
import '../widgets/auth_scaffold.dart';

/// Email ke reset link se app khulne par ye screen aati hai
/// (router passwordRecoveryProvider dekh kar yahan bhejta hai).
class SetNewPasswordScreen extends ConsumerStatefulWidget {
  const SetNewPasswordScreen({super.key});

  @override
  ConsumerState<SetNewPasswordScreen> createState() =>
      _SetNewPasswordScreenState();
}

class _SetNewPasswordScreenState extends ConsumerState<SetNewPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  AppException? _error;
  bool _passwordSaved = false;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_passwordSaved) {
      await _leave(passwordUpdated: true);
      return;
    }
    FocusScope.of(context).unfocus();
    if (_error != null) setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;

    await ref
        .read(authControllerProvider.notifier)
        .updatePassword(_password.text);
    if (!mounted) return;
    if (ref.read(authControllerProvider).hasError) return;

    setState(() => _passwordSaved = true);
    await _leave(passwordUpdated: true);
  }

  // Reset ka session khatam karke Sign In par bhejta hai.
  // Pehle signOut, phir flag false, warna router beech mein home khol deta hai.
  Future<void> _leave({bool passwordUpdated = false}) async {
    final recovery = ref.read(passwordRecoveryProvider.notifier);
    try {
      await ref.read(authRepositoryProvider).signOut();
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = passwordUpdated
              ? const AppException(
                  'Password updated. Please try signing out again.',
                )
              : AppException.from(error),
        );
      }
      return;
    }
    if (!mounted) {
      recovery.set(false);
      return;
    }
    ref.invalidate(currentUserProvider);
    await ref.read(currentUserProvider.future);
    if (mounted) {
      context.go(
        passwordUpdated ? RouteNames.passwordUpdated : RouteNames.signIn,
      );
    }
    recovery.set(false);
  }

  @override
  Widget build(BuildContext context) {
    final loading = ref.watch(authControllerProvider).isLoading;
    ref.listen(authControllerProvider, (_, next) {
      if (next.hasError) {
        setState(() => _error = AppException.from(next.error!));
      }
    });

    final theme = Theme.of(context);
    final matches = _confirm.text.isNotEmpty && _confirm.text == _password.text;

    return AuthScaffold(
      isLoading: loading,
      loadingMessage: 'Saving your password...',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.lock_reset,
                  color: AppColors.primary,
                  size: 28,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('Set New Password', style: theme.textTheme.headlineMedium),
            const SizedBox(height: 6),
            Text(
              'Your new password must be different from previous passwords '
              'to ensure your pet records remain secure.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            AppTextField(
              label: 'New Password',
              controller: _password,
              prefixIcon: Icons.key_outlined,
              isPassword: true,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              enabled: !loading,
              labelTrailing: const Text(
                'Enter 8+ chars',
                style: TextStyle(color: AppColors.textHint, fontSize: 12.5),
              ),
              onChanged: (_) => setState(() {}),
              validator: Validators.password,
            ),
            const SizedBox(height: 12),
            PasswordRequirements(password: _password.text),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Confirm New Password',
              controller: _confirm,
              prefixIcon: Icons.lock_outline,
              isPassword: true,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.newPassword],
              enabled: !loading,
              labelTrailing: matches
                  ? const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.check_circle,
                          size: 16,
                          color: AppColors.success,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Passwords match',
                          style: TextStyle(
                            color: AppColors.success,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    )
                  : null,
              onChanged: (_) => setState(() {}),
              validator: Validators.confirmPassword(() => _password.text),
            ),
            const SizedBox(height: 20),
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              alignment: Alignment.topCenter,
              child: _error == null
                  ? const SizedBox(width: double.infinity)
                  : Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: ErrorBanner.fromException(
                        _error!,
                        onClose: () => setState(() => _error = null),
                      ),
                    ),
            ),
            AppButton(
              label: _passwordSaved
                  ? 'Continue to Sign In'
                  : 'Save New Password',
              icon: Icons.arrow_forward,
              onPressed: _submit,
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: loading
                  ? null
                  : () => _leave(passwordUpdated: _passwordSaved),
              icon: const Icon(Icons.arrow_back, size: 18),
              label: const Text('Return to Sign In'),
            ),
          ],
        ),
      ),
    );
  }
}
