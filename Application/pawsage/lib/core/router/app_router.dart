import 'dart:async';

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
import '../../features/owner_home/presentation/screens/owner_home_screen.dart';
import '../../features/vet_home/presentation/screens/vet_home_screen.dart';
import '../../features/vaccination/data/services/vaccination_reminder_service.dart';
import '../../features/vaccination/presentation/screens/record_vaccination_screen.dart';
import '../../features/vaccination/presentation/screens/vaccination_schedule_screen.dart';
import '../../features/health_records/presentation/screens/add_record_screen.dart';
import '../../features/health_records/presentation/screens/pet_timeline_screen.dart';
import '../../features/health_records/presentation/screens/record_detail_screen.dart';
import 'route_names.dart';

String homeFor(AppUser user) {
  switch (user.role) {
    case UserRole.owner:
      return RouteNames.ownerHome;
    case UserRole.admin:
      return RouteNames.adminHome;
    case UserRole.vet:
      if (!user.hasVetApplication) return RouteNames.vetRegistration;
      return user.isApprovedVet ? RouteNames.vetHome : RouteNames.vetVerification;
  }
}

Future<void> _initializeVaccinationReminders(GoRouter router) async {
  try {
    final launchedPetId =
        await VaccinationReminderService.instance.initialize(
      onNotificationTap: (petId) async {
        final location = Uri(
          path: RouteNames.vaccinationSchedule,
          queryParameters: {'petId': petId},
        ).toString();
        router.go(location);
      },
    );

    if (launchedPetId != null) {
      final location = Uri(
        path: RouteNames.vaccinationSchedule,
        queryParameters: {'petId': launchedPetId},
      ).toString();
      router.go(location);
    }
  } catch (error, stackTrace) {
    debugPrint('Vaccination reminder initialization failed: $error');
    debugPrintStack(stackTrace: stackTrace);
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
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
    if (ref.read(passwordRecoveryProvider)) {
      return loc == RouteNames.setNewPassword ? null : RouteNames.setNewPassword;
    }
    if (ref.read(vetRegistrationInProgressProvider)) return null;
    final auth = ref.read(currentUserProvider);
    if (auth.isLoading) return loc == RouteNames.splash ? null : RouteNames.splash;
    final user = auth.value;
    final isPublic = RouteNames.publicRoutes.contains(loc);
    if (user == null) return isPublic ? null : RouteNames.signIn;
    final home = homeFor(user);
    if (isPublic || loc == RouteNames.splash) return home;

    switch (user.role) {
      case UserRole.owner:
        return loc.startsWith(RouteNames.ownerHome) ? null : home;
      case UserRole.admin:
        return loc.startsWith(RouteNames.adminHome) ? null : home;
      case UserRole.vet:
        if (!user.hasVetApplication) {
          return loc == RouteNames.vetRegistration ? null : RouteNames.vetRegistration;
        }
        if (!loc.startsWith(RouteNames.vetHome)) return home;
        if (!user.isApprovedVet && loc != RouteNames.vetVerification) return home;
        if (user.isApprovedVet && loc == RouteNames.vetVerification) return home;
        return null;
    }
  }

  final router = GoRouter(
    initialLocation: RouteNames.splash,
    refreshListenable: refresh,
    redirect: redirect,
    routes: [
      GoRoute(path: RouteNames.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(path: RouteNames.signIn, builder: (_, _) => const SignInScreen()),
      GoRoute(path: RouteNames.signUp, builder: (_, _) => const SignUpScreen()),
      GoRoute(path: RouteNames.forgotPassword, builder: (_, _) => const ForgotPasswordScreen()),
      GoRoute(path: RouteNames.setNewPassword, builder: (_, _) => const SetNewPasswordScreen()),
      GoRoute(path: RouteNames.ownerHome, builder: (_, _) => const OwnerHomeScreen()),
      GoRoute(
        path: RouteNames.recordVaccination,
        builder: (_, _) => const RecordVaccinationScreen(),
      ),
      GoRoute(
        path: RouteNames.vaccinationSchedule,
        builder: (_, state) => VaccinationScheduleScreen(
          petId: state.uri.queryParameters['petId'],
        ),
      ),
      GoRoute(
        path: RouteNames.petTimelinePattern,
        builder: (_, state) => PetTimelineScreen(
          petId: state.pathParameters['petId']!,
        ),
      ),
      GoRoute(
        path: RouteNames.addRecordPattern,
        builder: (_, state) => AddRecordScreen(
          petId: state.pathParameters['petId']!,
        ),
      ),
      GoRoute(
        path: RouteNames.recordDetailPattern,
        builder: (_, state) => RecordDetailScreen(
          recordId: state.pathParameters['recordId']!,
        ),
      ),
      GoRoute(path: RouteNames.vetHome, builder: (_, _) => const VetHomeScreen()),
      GoRoute(
        path: RouteNames.vetRegistration,
        builder: (_, _) => const SignUpScreen(vetApplicationOnly: true),
      ),
      GoRoute(
        path: RouteNames.vetVerification,
        builder: (_, _) => const VetVerificationPendingScreen(),
      ),
      GoRoute(path: RouteNames.adminHome, builder: (_, _) => const AdminHomeScreen()),
    ],
  );

  unawaited(_initializeVaccinationReminders(router));
  return router;
});
