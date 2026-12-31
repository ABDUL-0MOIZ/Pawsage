import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';

import '../../../../core/widgets/app_botton.dart';
import '../../domain/entities/verification_status.dart';
import '../providers/auth_providers.dart';

/// Vet ka license approve hone tak yahi screen dikhti hai (AA-01).
class VetVerificationPendingScreen extends ConsumerWidget {
  const VetVerificationPendingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(currentUserProvider).value?.vetStatus;
    final rejected = status == VerificationStatus.rejected;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 40,
                backgroundColor:
                    rejected ? AppColors.errorFill : AppColors.primarySoft,
                child: Icon(
                  rejected ? Icons.error_outline : Icons.hourglass_top,
                  size: 40,
                  color: rejected ? AppColors.error : AppColors.primary,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                rejected ? 'Application Rejected' : 'Verification Pending',
                style: Theme.of(context).textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                rejected
                    ? 'We could not verify your documents. Please contact support.'
                    : 'Your degree and license are under review. '
                        'Bookings will open once an admin approves your account.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 32),
              AppButton(
                label: 'Sign Out',
                onPressed: () => ref.read(authRepositoryProvider).signOut(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
