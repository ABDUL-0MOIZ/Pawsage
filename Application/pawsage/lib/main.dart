import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/env.dart';
import 'core/config/secure_local_storage.dart';
import 'core/services/appointment_notification_service.dart';
import 'core/router/app_router.dart';
import 'core/router/route_names.dart';
import 'features/vaccination/data/services/vaccination_reminder_service.dart';
import 'package:go_router/go_router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (Env.supabaseUrl.isEmpty || Env.supabaseAnonKey.isEmpty) {
    throw StateError(
      'Supabase configuration missing. Run with --dart-define-from-file=env.json',
    );
  }

  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabaseAnonKey,
    authOptions: FlutterAuthClientOptions(
      localStorage: SecureLocalStorage(),
    ),
  );

  // Initialize appointment alerts first so vaccination initialization retains
  // its notification-tap callback on the shared platform plugin.
  try {
    await AppointmentNotificationService.instance.initialize();
  } catch (error) {
    debugPrint('Appointment notifications unavailable: $error');
  }

  final initialPetId = await VaccinationReminderService.instance.initialize(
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
