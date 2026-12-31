# Zawar Sprint 1–2 integration handoff

## Baseline and scope
- Moeez baseline: `addc06a1bdc6abdf34dd2b7b34fa12da14296b38`.
- Husnain reference: `74b4cad1d40a06467696257c1e2921f38b951c55`.
- Abrar's appointment-management implementation: `95fc73313722fbf9384af2c6b02cf27260b81f8c`.
- Zawar pre-integration snapshot: `cd85479cef73daa2f6f4efba85999952718cfd5f`.

This branch incorporates the shared Moeez application baseline. Keep the existing owner dashboard, PetStore/pet form, vaccination history, auth, restricted-account guard, routes, and dependencies. Do not replace them with the earlier standalone My Pets screen. The previous Zawar implementations remain in Git history; they are superseded by the shared pet and health-record implementation. The redundant Zawar migrations and duplicate pet UI were not carried into the integrated tree.

## Database contract — confirm with Moeez before deployment
The numbered `Supabase/Migration/001-007` files and Moeez's PetStore expect:
- pets: id, owner_id, name, species ('Cat' or 'Dog'), required breed, age (nonnegative), weight (positive), optional photo with owner-prefix storage path.
- vet_profiles: user_id and verification_status.
- health_records: pet_id, record_type, record_date, title, details, source, created_by, created_at.
- consultation_requests: owner_id, vet_id, pet_id, reason, status, created_at; the new migration adds appointment_at and updated_at if absent.

The earlier mobile Save Pet failure (23502, pets.age NOT NULL) is consistent with this schema, not proof that deployment was missing. The shared pet form already collects age and weight, so do not add fabricated defaults or change production constraints. The previous lower-case species and missing age/weight payload was incompatible.

**Important:** Moeez's baseline also contains a separate timestamped Backend/supabase migration sequence with incompatible pet/vet columns. Do not apply both baseline sequences to the same project. The team must confirm which schema is actually deployed, including health_records and consultation_requests, and own the final reconciliation. `Supabase/Migration/008_appointment_management.sql` is for the numbered baseline only. It aborts if consultation_requests or vet_profiles.user_id is missing. It is an additive appointment extension; it does not create another pets, health_records or consultation_requests table. It retains the existing role/transition checks and unique accepted-slot index; existing duplicate accepted bookings must be reconciled before deployment. Do not run both this extension and an alternate appointment-management migration. Moeez is responsible for reviewing and applying migrations to a test project and then deployment. No production SQL was executed.

Read-only schema inspection:
```sql
select table_name, column_name, data_type, is_nullable
from information_schema.columns
where table_schema = 'public'
  and table_name in ('pets', 'vet_profiles', 'health_records', 'consultation_requests', 'vet_availability_slots')
order by table_name, ordinal_position;
```

## Flutter integration
- Owner: existing Vets tab -> My appointments; existing Find a Vet flow remains unchanged.
- Vet: existing Appointments/Consultations tab -> Manage appointments; refresh the request inbox after returning.
- Health history: use existing selected pet -> Health History (including vaccination history).
- Reuse Abrar's typed appointment entities, repository interface, implementation, data source, Riverpod providers and screen to avoid parallel incompatible implementations. These files are the same as the inspected Abrar branch; the existing shared consultation entry points have only an additional navigation button. The old PetManagementScreen declared the same Dart part files as OwnerHomeScreen even though those parts belong to OwnerHomeScreen. A small compatibility wrapper now shares OwnerWorkspace and retains openAddOnStart, PetAction, and preview/test entry points. Gradle plugin is set to 9.1.1, the patch version that cleared the previous physical-device build blocker with Gradle 9.3.1. No other teammate feature was intentionally replaced. Future merge with Abrar's independently changed dashboard still requires review.

## Verification
1. In a test Supabase project, verify the agreed schema, then apply 008 only if appropriate.
2. From Application/pawsage, run `flutter pub get`, `flutter analyze`, `flutter test` and `flutter run --dart-define-from-file=env.json` using approved local configuration. Never add secrets.
3. Run `test/appointment_management_test.dart` first (widget tests are not live DB tests).
4. Execute the rollback-based SQL tests in Backend/supabase/tests only in a disposable/test project. Run appointment_schema_test after 008 and the Sprint 1 privacy and history tests after 001–006. Expected results are in the tests; no execution is claimed.
5. On a physical phone, test Sprint 2 with an approved vet and a test owner/pet: availability, request, acceptance, status, reschedule, cancellation and double-booking denial. Then test Sprint 1 save/view pet, health records and owner privacy. Capture expected vs actual outputs.
6. See QA_RESULTS.md for previous mobile evidence and pending retest.

No Sprint 3 code, database deployment, main-branch merge, or new mobile PASS was performed for this integration update. Flutter/PostgreSQL executables were unavailable in the remote authoring environment; the local QA branch on Zawar's laptop was not accessible. The results therefore require fresh build and runtime verification.
