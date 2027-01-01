import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/error_banner.dart';
import '../providers/auth_controller.dart';
import '../widgets/auth_page_layout.dart';

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  AppException? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_error != null) setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    await ref
        .read(authControllerProvider.notifier)
        .signIn(email: _email.text, password: _password.text);
  }

  @override
  Widget build(BuildContext context) {
    final loading = ref.watch(authControllerProvider).isLoading;
    ref.listen(authControllerProvider, (_, next) {
      if (next.hasError) {
        setState(() => _error = AppException.from(next.error!));
      }
    });

    return AuthPageLayout(
      footer: [
        AuthPrimaryButton(
          label: loading ? 'Signing in...' : 'Sign in',
          onPressed: loading ? null : _submit,
        ),
        TextButton(
          onPressed: loading ? null : () => context.push(RouteNames.signUp),
          child: const Text('New here? Create an account'),
        ),
      ],
      children: [
        const AuthBrand(),
        const SizedBox(height: 20),
        const AuthPhoto(
          asset: 'assets/auth/signin-cat.png',
          aspectRatio: 217 / 94,
        ),
        const SizedBox(height: 25),
        const Text('Welcome back', style: authTitleStyle),
        const SizedBox(height: 6),
        const Text('Sign in to your Pawsage account.', style: authBodyStyle),
        const SizedBox(height: 24),
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                label: 'Email address',
                hint: 'name@example.com',
                controller: _email,
                prefixIcon: Icons.mail_outline,
                iconAtEnd: true,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                enabled: !loading,
                validator: Validators.email,
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: 'Password',
                hint: 'Enter password',
                controller: _password,
                isPassword: true,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                enabled: !loading,
                validator: (value) => Validators.required(value, 'Password'),
              ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: loading
                ? null
                : () => context.push(RouteNames.forgotPassword),
            child: const Text('Forgot password?'),
          ),
        ),
        if (_error != null)
          ErrorBanner.fromException(
            _error!,
            onClose: () => setState(() => _error = null),
          ),
        const SizedBox(height: 20),
      ],
    );
  }
}
