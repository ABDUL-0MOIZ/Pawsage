# Supabase setup

1. Create a Supabase project and set the Flutter `SUPABASE_URL` and publishable key in `Application/pawsage/env.json` (keep that file out of source control).
2. Apply `migrations/202612170001_auth_registration.sql` in the Supabase SQL Editor or with the Supabase CLI.
3. For the current registration sprint, turn off **Confirm email** in Supabase Auth settings. The app uploads vet documents immediately after account creation and requires the new authenticated session. If email confirmation is enabled, complete the email verification and sign-in/resume flow before enabling vet registration in production.
4. Create admin accounts through a trusted server or Supabase dashboard by setting `profiles.role = 'admin'`. Never ship the service-role key in Flutter.

The migration creates `profiles` and `vet_profiles`, a signup trigger, row-level security policies, and the private `vet-documents` bucket. Vet applications remain `pending`; an admin reviews them manually. AI verification is not part of this sprint.
