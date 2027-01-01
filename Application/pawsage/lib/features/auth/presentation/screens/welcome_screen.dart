import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_names.dart';
import '../widgets/auth_page_layout.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) => AuthPageLayout(
    footer: [
      AuthPrimaryButton(
        label: 'Sign in',
        onPressed: () => context.go(RouteNames.signIn),
      ),
      TextButton(
        onPressed: () => context.go(RouteNames.signUp),
        child: const Text('Create an account'),
      ),
    ],
    children: [
      const AuthBrand(),
      const SizedBox(height: 22),
      const AuthPhoto(
        asset: 'assets/auth/welcome-cat.png',
        aspectRatio: 217 / 243,
      ),
      const SizedBox(height: 26),
      const Text('Pet care, together.', style: authTitleStyle),
      const SizedBox(height: 12),
      const Text(
        'Your pets, their health records and the vets who care for them. All in one place.',
        style: authBodyStyle,
      ),
      const SizedBox(height: 24),
    ],
  );
}
