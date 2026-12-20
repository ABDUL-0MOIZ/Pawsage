import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../errors/app_exception.dart';

/// Form ke andar dikhne wala error box (snackbar ki jagah).
class ErrorBanner extends StatelessWidget {
  const ErrorBanner({
    super.key,
    required this.message,
    this.title = 'Something went wrong',
    this.icon = Icons.error_outline_rounded,
    this.onClose,
  });

  factory ErrorBanner.fromException(AppException e, {VoidCallback? onClose}) {
    return ErrorBanner(
      title: e.title,
      message: e.message,
      icon: e.isNetwork ? Icons.wifi_off_rounded : Icons.error_outline_rounded,
      onClose: onClose,
    );
  }

  final String title;
  final String message;
  final IconData icon;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    // liveRegion: screen reader error khud announce karta hai
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(14, 12, onClose == null ? 14 : 4, 12),
        decoration: BoxDecoration(
          color: AppColors.errorFill,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0x33C62828)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(icon, color: AppColors.error, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.error,
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    message,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13.5,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            if (onClose != null)
              IconButton(
                tooltip: 'Dismiss',
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.close,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
                onPressed: onClose,
              ),
          ],
        ),
      ),
    );
  }
}
