import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/supabse_clint.dart';
import '../../data/datasources/auth_remote_datasource.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';

final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>(
  (ref) => AuthRemoteDataSource(ref.watch(supabaseProvider)),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepositoryImpl(ref.watch(authRemoteDataSourceProvider)),
);

/// Logged-in user (null = signed out). Router isi ko dekh kar redirect karta hai.
final currentUserProvider = StreamProvider<AppUser?>(
      (ref) => ref.watch(authRepositoryProvider).watchCurrentUser(),
  retry: (retryCount, error) => null,
);
class VetRegistrationInProgress extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) => state = value;
}

final vetRegistrationInProgressProvider =
NotifierProvider<VetRegistrationInProgress, bool>(
  VetRegistrationInProgress.new,
);

class PasswordRecovery extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) => state = value;
}

final passwordRecoveryProvider =
NotifierProvider<PasswordRecovery, bool>(PasswordRecovery.new);