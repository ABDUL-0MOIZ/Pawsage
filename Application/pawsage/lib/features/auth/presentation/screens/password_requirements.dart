import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/validators.dart';

/// Password likhte waqt live checklist.
class PasswordRequirements extends StatelessWidget {
  const PasswordRequirements({super.key, required this.password});

  final String password;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.inputFill,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'PASSWORD REQUIREMENTS',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: AppColors.textHint,
            ),
          ),
          const SizedBox(height: 12),
          _Rule('At least 8 characters', PasswordRules.minLength(password)),
          const SizedBox(height: 8),
          _Rule('Contains at least 1 number', PasswordRules.hasNumber(password)),
          const SizedBox(height: 8),
          _Rule(
            'Contains 1 special symbol (!@#\$%^&*)',
            PasswordRules.hasSpecial(password),
          ),
        ],
      ),
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule(this.text, this.met);

  final String text;
  final bool met;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$text, ${met ? 'met' : 'not met'}',
      child: ExcludeSemantics(
        child: Row(
          children: [
            Icon(
              met ? Icons.check_circle : Icons.radio_button_unchecked,
              size: 20,
              color: met ? AppColors.success : AppColors.textHint,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 13.5,
                  color: met ? AppColors.textPrimary : AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
