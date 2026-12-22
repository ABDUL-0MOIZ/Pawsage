# Pawsage Sprint 2 — Zawar

## Integration prerequisites
The current Zawar branch does not contain the complete merged Flutter feature tree. Work on a local integration branch based on the team's agreed baseline; preserve Zawar's Sprint 1 commits. Do not run both competing create-table migrations. Abrar's Backend/supabase/migrations/20261222041909_appointments_and_vet_directory.sql and 20261222041923_appointments_policy_tuning.sql are the assumed canonical baseline; Husnain's Supabase/Migration/007_vet_directory_consultations.sql uses vet_profiles.user_id rather than id and lacks appointment_at. Team must reconcile this, including clinic_name and directory RLS, before deploying. The new migration extends the shared table, not a second appointment table. Verify actual vet profile identifier and approved lookup. Existing duplicate accepted slots must be resolved before the unique index can be installed. Legacy appointments are not automatically converted to availability slots.

## File locations (relative to repo root)
- Backend/supabase/migrations/202612230001_appointment_management.sql
- Application/pawsage/lib/features/appointment_management/data/appointment_repository.dart
- Application/pawsage/lib/features/appointment_management/presentation/providers/appointment_providers.dart
- Application/pawsage/lib/features/appointment_management/presentation/screens/appointment_management_screen.dart
- Application/pawsage/test/appointment_management_test.dart
- Backend/supabase/tests/appointment_schema_test.sql
- docs/sprint2/zawar/INTEGRATION.md and DESIGN_AND_TESTS.md

## Navigation integration
Do not replace shared dashboards or routers. In Abrar's features/vet_home/presentation/screens/vet_appointments_tab.dart and features/owner_home/presentation/screens/appointments_screen.dart add this import:
```dart
import '../../../appointment_management/presentation/screens/appointment_management_screen.dart';
```
In each existing screen's ListView children, add the following button (vet version shown; owner version uses false):
```dart
OutlinedButton(
  onPressed: () async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => const AppointmentManagementScreen(isVet: true),
    ));
    if (context.mounted) ref.invalidate(vetAppointmentsProvider);
  },
  child: const Text('Manage appointments'),
),
```
For owner use ownerAppointmentsProvider instead and add the button to the Scaffold appBar actions so it is visible even when the existing list is empty. For vet, remove the existing pending accept/date-picker controls or redirect them to the new screen: the old arbitrary time picker will now be rejected unless a published slot matches. Keep Abrar's upcoming/history and realtime providers. If Husnain's ConsultationsTab is the final dashboard, add the vet button there and invalidate _inbox(user.id) on return instead. Agree navigation with teammates; these shared-file edits are deliberately not supplied as replacements. The new screen has manual refresh, while existing screens retain their realtime listeners.

## Run
1. In a test Supabase project apply the agreed baseline migrations, then this SQL migration using the SQL editor or the team's migration CLI. Never apply unreviewed migrations to production.
2. From repository root: cd Application/pawsage.
3. flutter pub get, flutter analyze, flutter test, then flutter run --dart-define-from-file=env.json (use your local valid Supabase publishable configuration). Select an emulator or Chrome when prompted. Do not commit secrets.
4. Sign in as an approved vet -> Appointments/Consultations -> Manage appointments -> add a future slot. Sign in as owner -> search approved vet -> request consultation. Sign back in as vet -> accept and select slot. Owner -> My appointments -> Manage appointments -> status, reschedule or cancel.
5. Run SQL smoke test in test project and execute the manual scenarios in DESIGN_AND_TESTS.md.

## Decisions and limitations
30-minute discrete slots; owner can directly reschedule an accepted future appointment to a published free slot, vet can also reschedule. Cancellation frees the slot. Existing status vocabulary retained. No new dependency. No Figma project created; wireframe spec supplied. No Flutter/Dart/Postgres runtime available in the authoring environment, so compilation and database execution remain unverified. Exact PB IDs require Chapter 3. Do not claim final integration is complete until the baseline is reconciled and tests pass.
