import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

enum AppSnackBarType { error, success, info, warning }

/// Shows a short message with a color that matches its purpose.
void showAppSnackBar(
  BuildContext context,
  String message, {
  AppSnackBarType type = AppSnackBarType.info,
}) {
  final colors = _snackBarColors(type);

  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(colors.$1, color: colors.$2, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: colors.$3,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
}

(IconData, Color, Color) _snackBarColors(AppSnackBarType type) {
  switch (type) {
    case AppSnackBarType.error:
      return (Icons.error_outline_rounded, Colors.white, AppColors.error);
    case AppSnackBarType.success:
      return (Icons.check_circle_outline_rounded, Colors.white, AppColors.success);
    case AppSnackBarType.info:
      return (Icons.info_outline_rounded, Colors.white, const Color(0xFF1769AA));
    case AppSnackBarType.warning:
      return (Icons.warning_amber_rounded, Colors.white, const Color(0xFF9A6700));
  }
}
