import 'package:flutter/material.dart';

class AuthPageStyle {
  static const background = Color(0xFFF1F3EF);
  static const green = Color(0xFF145847);
  static const ink = Color(0xFF153B32);
  static const muted = Color(0xFF50655D);
}

/// Keeps the footer near the bottom while allowing the page to scroll with the keyboard.
class AuthPageLayout extends StatelessWidget {
  const AuthPageLayout({
    super.key,
    required this.children,
    this.footer = const [],
  });

  final List<Widget> children;
  final List<Widget> footer;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AuthPageStyle.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 440,
                  minHeight: constraints.maxHeight,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: children,
                      ),
                      if (footer.isNotEmpty)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: footer,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AuthBrand extends StatelessWidget {
  const AuthBrand({super.key});

  @override
  Widget build(BuildContext context) => const Row(
    children: [
      Icon(Icons.pets_outlined, color: AuthPageStyle.green, size: 25),
      SizedBox(width: 7),
      Text(
        'Pawsage',
        style: TextStyle(
          color: AuthPageStyle.green,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
      ),
    ],
  );
}

class AuthPhoto extends StatelessWidget {
  const AuthPhoto({super.key, required this.asset, required this.aspectRatio});

  final String asset;
  final double aspectRatio;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(18),
    child: AspectRatio(
      aspectRatio: aspectRatio,
      child: Image.asset(asset, fit: BoxFit.cover, excludeFromSemantics: true),
    ),
  );
}

class AuthPrimaryButton extends StatelessWidget {
  const AuthPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 50,
    child: ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: AuthPageStyle.green,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
      child: Text(label),
    ),
  );
}

const authTitleStyle = TextStyle(
  color: AuthPageStyle.ink,
  fontSize: 26,
  fontWeight: FontWeight.w800,
  letterSpacing: -0.8,
  height: 1.15,
);

const authBodyStyle = TextStyle(
  color: AuthPageStyle.muted,
  fontSize: 14,
  height: 1.45,
);
