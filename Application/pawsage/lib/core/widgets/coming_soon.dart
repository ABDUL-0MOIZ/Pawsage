import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../utils/snackbar.dart';

void showComingSoon(BuildContext context, [String feature = 'This feature']) {
  showAppSnackBar(context, '$feature is coming soon.');
}

/// Jo tab abhi nahi bana uski jagah.
class ComingSoonTab extends StatelessWidget {
  const ComingSoonTab({
    super.key,
    required this.title,
    required this.icon,
    this.message = 'This section is being built and will be available soon.',
  });

  final String title;
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 36,
                backgroundColor: AppColors.primarySoft,
                child: Icon(icon, size: 34, color: AppColors.primary),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: theme.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

