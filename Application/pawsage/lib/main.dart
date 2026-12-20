import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/router/app_router.dart';
import 'core/router/route_names.dart';
import 'features/vaccination/data/services/vaccination_reminder_service.dart';
import 'core/config/env.dart';
import 'core/config/secure_local_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  assert(
    Env.supabaseUrl.isNotEmpty && Env.supabaseAnonKey.isNotEmpty,
    'env.json missing. Run with --dart-define-from-file=env.json',
  );
  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabaseAnonKey,
    authOptions: FlutterAuthClientOptions(localStorage: SecureLocalStorage()),
  );

  final initialPetId =
      await VaccinationReminderService.instance.initialize(
    onNotificationTap: (petId) async {
      final context = rootNavigatorKey.currentContext;
      if (context != null) {
        GoRouter.of(context).go(
          '${RouteNames.vaccinationSchedule}?petId=${Uri.encodeComponent(petId)}',
        );
      }
    },
  );

  runApp(const ProviderScope(child: PawsageApp()));

  if (initialPetId != null) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = rootNavigatorKey.currentContext;
      if (context != null) {
        GoRouter.of(context).go(
          '${RouteNames.vaccinationSchedule}?petId=${Uri.encodeComponent(initialPetId)}',
        );
      }
    });
  }
}
