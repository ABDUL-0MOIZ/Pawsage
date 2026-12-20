import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/admin/presentation/screens/admin_home_screen.dart';
import '../../features/auth/domain/entities/app_user.dart';
import '../../features/auth/domain/entities/user_role.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/auth/presentation/screens/set_new_password_screen.dart';
import '../../features/auth/presentation/screens/sign_in_screen.dart';
import '../../features/auth/presentation/screens/sign_up_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/auth/presentation/screens/vet_verification_pending_screen.dart';
import '../../features/health_records/presentation/screens/add_record_screen.dart';
import '../../features/health_records/presentation/screens/pet_timeline_screen.dart';
import '../../features/health_records/presentation/screens/record_detail_screen.dart';
import '../../features/owner_home/presentation/screens/owner_home_screen.dart';
import '../../features/pets/presentation/screens/add_pet_screen.dart';
import '../../features/vet_home/presentation/screens/vet_home_screen.dart';
import 'route_names.dart';

/// Role (aur vet ke liye approval status) ke hisab se home screen.
String homeFor(AppUser user) {
  switch (user.role) {
    case UserRole.owner:
      return RouteNames.ownerHome;
    case UserRole.admin:
      return RouteNames.adminHome;
    case UserRole.vet:
      if (!user.hasVetApplication) return RouteNames.vetRegistration;
      return user.isApprovedVet
          ? RouteNames.vetHome
          : RouteNames.vetVerification;
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  // Auth state badle to router redirect dobara chalata hai
  final refresh = ValueNotifier<int>(0);
  ref.listen(currentUserProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);
  ref.listen(passwordRecoveryProvider, (_, _) => refresh.value++);
  final recoverySub = ref
      .read(authRepositoryProvider)
      .passwordRecoveryRequests
      .listen((_) => ref.read(passwordRecoveryProvider.notifier).set(true));
  ref.onDispose(recoverySub.cancel);
  String? redirect(context, state) {
    final loc = state.matchedLocation;

    // Reset link se aane wale user ko yahin rehne do
    // Reset link se aaya ho to Set New Password par hi rakho
    if (ref.read(passwordRecoveryProvider)) {
      return loc == RouteNames.setNewPassword ? null : RouteNames.setNewPassword;
    }
    if (ref.read(vetRegistrationInProgressProvider)) return null;
    final auth = ref.read(currentUserProvider);
    if (auth.isLoading) {
      return loc == RouteNames.splash ? null : RouteNames.splash;
    }

    final user = auth.value;
    final isPublic = RouteNames.publicRoutes.contains(loc);

    // Signed out
    if (user == null) return isPublic ? null : RouteNames.signIn;

    // Signed in: login screens ya splash par na rukein
    final home = homeFor(user);
    if (isPublic || loc == RouteNames.splash) return home;

    // Role guard (AA-02: owner admin screens nahi khol sakta)
    switch (user.role) {
      case UserRole.owner:
        return loc.startsWith(RouteNames.ownerHome) ? null : home;
      case UserRole.admin:
        return loc.startsWith(RouteNames.adminHome) ? null : home;
      case UserRole.vet:
        if (!user.hasVetApplication) {
          return loc == RouteNames.vetRegistration
              ? null
              : RouteNames.vetRegistration;
        }
        if (!loc.startsWith(RouteNames.vetHome)) return home;
        if (!user.isApprovedVet && loc != RouteNames.vetVerification) {
          return home;
        }
        if (user.isApprovedVet && loc == RouteNames.vetVerification) {
          return home;
        }
        return null;
    }
  }

  return GoRouter(
    initialLocation: RouteNames.splash,
    refreshListenable: refresh,
    redirect: redirect,
    routes: [
      GoRoute(path: RouteNames.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(path: RouteNames.signIn, builder: (_, _) => const SignInScreen()),
      GoRoute(path: RouteNames.signUp, builder: (_, _) => const SignUpScreen()),
      GoRoute(
        path: RouteNames.forgotPassword,
        builder: (_, _) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: RouteNames.setNewPassword,
        builder: (_, _) => const SetNewPasswordScreen(),
      ),
      GoRoute(
        path: RouteNames.ownerHome,
        builder: (_, _) => const OwnerHomeScreen(),
      ),
      GoRoute(
        path: RouteNames.addPet,
        builder: (_, _) => const AddPetScreen(),
      ),
      GoRoute(
        path: RouteNames.petTimelinePattern,
        builder: (_, state) =>
            PetTimelineScreen(petId: state.pathParameters['petId']!),
      ),
      GoRoute(
        path: RouteNames.addRecordPattern,
        builder: (_, state) =>
            AddRecordScreen(petId: state.pathParameters['petId']!),
      ),
      GoRoute(
        path: RouteNames.recordDetailPattern,
        builder: (_, state) =>
            RecordDetailScreen(recordId: state.pathParameters['recordId']!),
      ),
      GoRoute(
        path: RouteNames.vetHome,
        builder: (_, _) => const VetHomeScreen(),
      ),
      GoRoute(
        path: RouteNames.vetRegistration,
        builder: (_, _) => const SignUpScreen(vetApplicationOnly: true),
      ),
      GoRoute(
        path: RouteNames.vetVerification,
        builder: (_, _) => const VetVerificationPendingScreen(),
      ),
      GoRoute(
        path: RouteNames.adminHome,
        builder: (_, _) => const AdminHomeScreen(),
      ),
    ],
  );
});
