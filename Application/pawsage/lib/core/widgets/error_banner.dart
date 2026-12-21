import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../errors/app_exception.dart';

enum AppNoticeType { error, success, info, warning }

/// Reusable message box. Its colors follow the kind of message being shown.
class ErrorBanner extends StatelessWidget {
  const ErrorBanner({
    super.key,
    required this.message,
    this.title = 'Something went wrong',
    this.icon,
    this.type = AppNoticeType.error,
    this.onClose,
  });

  factory ErrorBanner.fromException(
    AppException exception, {
    VoidCallback? onClose,
  }) {
    return ErrorBanner(
      title: exception.title,
      message: exception.message,
      icon: exception.isInfo
          ? Icons.info_outline_rounded
          : exception.isNetwork
              ? Icons.wifi_off_rounded
              : Icons.error_outline_rounded,
      type: exception.isInfo ? AppNoticeType.info : AppNoticeType.error,
      onClose: onClose,
    );
  }

  final String title;
  final String message;
  final IconData? icon;
  final AppNoticeType type;
  final VoidCallback? onClose;

  Color get _foreground {
    switch (type) {
      case AppNoticeType.error:
        return AppColors.error;
      case AppNoticeType.success:
        return AppColors.success;
      case AppNoticeType.info:
        return const Color(0xFF1769AA);
      case AppNoticeType.warning:
        return const Color(0xFF9A6700);
    }
  }

  Color get _background {
    switch (type) {
      case AppNoticeType.error:
        return AppColors.errorFill;
      case AppNoticeType.success:
        return const Color(0xFFEAF6EF);
      case AppNoticeType.info:
        return const Color(0xFFEAF3FC);
      case AppNoticeType.warning:
        return const Color(0xFFFFF5DF);
    }
  }

  IconData get _defaultIcon {
    switch (type) {
      case AppNoticeType.error:
        return Icons.error_outline_rounded;
      case AppNoticeType.success:
        return Icons.check_circle_outline_rounded;
      case AppNoticeType.info:
        return Icons.info_outline_rounded;
      case AppNoticeType.warning:
        return Icons.warning_amber_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(14, 12, onClose == null ? 14 : 4, 12),
        decoration: BoxDecoration(
          color: _background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _foreground.withValues(alpha: 0.20)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(icon ?? _defaultIcon, color: _foreground, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: _foreground,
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
