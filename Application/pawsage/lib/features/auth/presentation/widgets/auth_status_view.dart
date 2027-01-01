import 'package:flutter/material.dart';

class AuthStatusView extends StatelessWidget {
  const AuthStatusView({
    super.key,
    required this.title,
    required this.message,
    required this.buttonLabel,
    required this.onPressed,
    required this.onBack,
    this.warning = false,
    this.secondaryLabel,
    this.onSecondary,
  });

  final String title;
  final String message;
  final String buttonLabel;
  final VoidCallback onPressed;
  final VoidCallback onBack;
  final bool warning;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF145643);
    final media = MediaQuery.of(context);
    final height = media.size.height - media.padding.vertical - 28;

    return SizedBox(
      height: height < 520 ? 520 : height,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              tooltip: 'Back',
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back, size: 18, color: green),
              style: IconButton.styleFrom(
                backgroundColor: Colors.white,
                side: const BorderSide(color: Color(0xFFECEFEB)),
              ),
            ),
          ),
          const SizedBox(height: 64),
          Center(
            child: Container(
              width: 104,
              height: 104,
              decoration: BoxDecoration(
                color: warning
                    ? const Color(0xFFFCE6CC)
                    : const Color(0xFFDCEFE3),
                borderRadius: BorderRadius.circular(32),
              ),
              child: Icon(
                Icons.mail_outline,
                size: 46,
                color: warning ? const Color(0xFF8A4B1F) : green,
              ),
            ),
          ),
          const SizedBox(height: 40),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w800,
              color: Color(0xFF17251F),
            ),
          ),
          const SizedBox(height: 40),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                height: 1.5,
                color: Color(0xFF55655D),
              ),
            ),
          ),
          const Spacer(),
          FilledButton(
            onPressed: onPressed,
            style: FilledButton.styleFrom(
              backgroundColor: green,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(buttonLabel),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 48,
            child: secondaryLabel == null
                ? null
                : TextButton(
                    onPressed: onSecondary,
                    style: TextButton.styleFrom(foregroundColor: green),
                    child: Text(secondaryLabel!),
                  ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
