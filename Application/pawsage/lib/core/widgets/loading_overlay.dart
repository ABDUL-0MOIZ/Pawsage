import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import 'paw_loader.dart';

/// Kaam chalte waqt screen halki dhundli ho jati hai aur taps block ho jate hain.
class LoadingOverlay extends StatelessWidget {
  const LoadingOverlay({
    super.key,
    required this.isLoading,
    required this.child,
    this.message,
  });

  final bool isLoading;
  final Widget child;
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        Positioned.fill(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: isLoading
                ? _Overlay(message: message)
                : const SizedBox.shrink(key: ValueKey('idle')),
          ),
        ),
      ],
    );
  }
}

class _Overlay extends StatelessWidget {
  const _Overlay({this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return Stack(
      key: const ValueKey('loading'),
      children: [
        const ModalBarrier(dismissible: false, color: Color(0x55000000)),
        Center(
          // liveRegion: screen reader message khud announce karta hai
          child: Semantics(
            liveRegion: true,
            label: message ?? 'Loading',
            child: Material(
              color: AppColors.surface,
              elevation: 6,
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const PawLoader(size: 56),
                    if (message != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        message!,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
