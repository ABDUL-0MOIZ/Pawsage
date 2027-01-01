import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/supabse_clint.dart';
import '../../../../core/utils/snackbar.dart';
import '../../domain/entities/verification_status.dart';
import '../providers/auth_providers.dart';
import '../widgets/auth_page_layout.dart';
import 'vet_update_documents_screen.dart';

// A new upload after the review note sends the application back for review.
final _updatedDocumentsProvider = FutureProvider.autoDispose
    .family<bool, (String, DateTime)>((ref, review) async {
      final rows = await ref
          .read(supabaseProvider)
          .from('vet_documents')
          .select('id')
          .eq('vet_id', review.$1)
          .gt('created_at', review.$2.toUtc().toIso8601String())
          .limit(1);
      return rows.isNotEmpty;
    });

class VetVerificationPendingScreen extends ConsumerStatefulWidget {
  const VetVerificationPendingScreen({super.key});

  @override
  ConsumerState<VetVerificationPendingScreen> createState() =>
      _VetVerificationPendingScreenState();
}

class _VetVerificationPendingScreenState
    extends ConsumerState<VetVerificationPendingScreen> {
  bool _signingOut = false;

  Future<void> _signOut() async {
    setState(() => _signingOut = true);
    try {
      await ref.read(authRepositoryProvider).signOut();
    } catch (_) {
      if (mounted) {
        showAppSnackBar(context, 'Could not sign out. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider).value;
    final rejected = user?.vetStatus == VerificationStatus.rejected;
    final note = user?.vetReviewNote;
    final reviewedAt = user?.vetReviewedAt;
    final hasRequest = !rejected && note != null && note.isNotEmpty;
    final updated = hasRequest && user != null && reviewedAt != null
        ? ref.watch(_updatedDocumentsProvider((user.id, reviewedAt))).value
        : false;
    if (hasRequest && updated != true) {
      return AuthPageLayout(
        footer: [
          AuthPrimaryButton(
            label: 'Update documents',
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const VetUpdateDocumentsScreen(),
                ),
              );
              if (!mounted) return;
              if (user != null && reviewedAt != null) {
                ref.invalidate(
                  _updatedDocumentsProvider((user.id, reviewedAt)),
                );
              }
            },
          ),
          TextButton(
            onPressed: _signingOut ? null : _signOut,
            child: const Text('Sign out'),
          ),
          const SizedBox(height: 24),
        ],
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton.filledTonal(
              tooltip: 'Sign out',
              onPressed: _signingOut ? null : _signOut,
              style: IconButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AuthPageStyle.green,
              ),
              icon: const Icon(Icons.arrow_back, size: 20),
            ),
          ),
          const SizedBox(height: 18),
          const Text('Changes requested', style: authTitleStyle),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AuthPageStyle.green,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.description_outlined, color: Color(0xFFBDE4D0)),
                SizedBox(height: 10),
                Text(
                  'Registration on hold',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'You cannot take consultations until your application is approved.',
                  style: TextStyle(color: Colors.white, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Reviewer’s note',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: AuthPageStyle.ink,
            ),
          ),
          const SizedBox(height: 10),
          Text(note, style: authBodyStyle),
          const SizedBox(height: 24),
        ],
      );
    }

    return AuthPageLayout(
      footer: [
        AuthPrimaryButton(
          label: _signingOut ? 'Signing out...' : 'Sign out',
          onPressed: _signingOut ? null : _signOut,
        ),
        const SizedBox(height: 36),
      ],
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: IconButton.filledTonal(
            tooltip: 'Sign out',
            onPressed: _signingOut ? null : _signOut,
            style: IconButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AuthPageStyle.green,
            ),
            icon: const Icon(Icons.arrow_back, size: 20),
          ),
        ),
        const SizedBox(height: 70),
        Center(
          child: Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              color: rejected
                  ? const Color(0xFFF8DED8)
                  : const Color(0xFFF5E0C7),
              borderRadius: BorderRadius.circular(28),
            ),
            child: Icon(
              rejected ? Icons.error_outline : Icons.schedule_outlined,
              size: 39,
              color: const Color(0xFF934819),
            ),
          ),
        ),
        const SizedBox(height: 28),
        Text(
          rejected ? 'Application rejected' : 'Application received',
          style: authTitleStyle,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        Text(
          rejected
              ? (note?.isNotEmpty == true
                    ? note!
                    : 'Your documents could not be approved. Please contact support.')
              : 'A reviewer will check your documents. Your vet dashboard becomes available after approval.',
          style: authBodyStyle,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 32),
      ],
    );
  }
}
