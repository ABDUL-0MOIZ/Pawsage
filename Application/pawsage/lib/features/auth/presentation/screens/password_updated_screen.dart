import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_names.dart';
import '../widgets/auth_page_layout.dart';

class PasswordUpdatedScreen extends StatelessWidget {
  const PasswordUpdatedScreen({super.key});

  @override
  Widget build(BuildContext context) => AuthPageLayout(
    footer: [
      AuthPrimaryButton(
        label: 'Sign in',
        onPressed: () => context.go(RouteNames.signIn),
      ),
      const SizedBox(height: 36),
    ],
    children: [
      Align(
        alignment: Alignment.centerLeft,
        child: IconButton.filledTonal(
          onPressed: () => context.go(RouteNames.signIn),
          style: IconButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: AuthPageStyle.green,
          ),
          icon: const Icon(Icons.arrow_back, size: 20),
        ),
      ),
      const SizedBox(height: 70),
      Center(
        child: Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            color: const Color(0xFFD5E9DF),
            borderRadius: BorderRadius.circular(28),
          ),
          child: const Icon(
            Icons.check_circle_outline_rounded,
            color: AuthPageStyle.green,
            size: 39,
          ),
        ),
      ),
      const SizedBox(height: 28),
      const Text(
        'Password updated',
        style: authTitleStyle,
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 20),
      const Text(
        'Sign in with your new password to continue.',
        style: authBodyStyle,
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 32),
    ],
  );
}
