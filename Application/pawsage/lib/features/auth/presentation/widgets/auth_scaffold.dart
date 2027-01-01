import 'package:flutter/material.dart';

import '../../../../core/widgets/loading_overlay.dart';

class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.child,
    this.isLoading = false,
    this.loadingMessage,
  });

  final Widget child;
  final bool isLoading;
  final String? loadingMessage;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8F4),
      body: LoadingOverlay(
        isLoading: isLoading,
        message: loadingMessage,
        child: SafeArea(
          // Image ki tarah content upar se shuru hota hai
          child: Align(
            alignment: Alignment.topCenter,
            child: SingleChildScrollView(
              keyboardDismissBehavior:
              ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 390),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AuthLogo extends StatelessWidget {
  const AuthLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: const Color(0xFFE5EEE8),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Icon(Icons.pets, color: Color(0xFF145643), size: 23),
    );
  }
}
