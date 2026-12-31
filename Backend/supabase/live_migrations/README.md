# Applied Pawsage cloud migrations

These two SQL files record migrations applied to the existing live Pawsage database on 2026-12-31, in timestamp order. They use the deployed schema's `vet_profiles.user_id` and retain the existing pet, clinic, owner and veterinarian data.

They are archived separately from the legacy bootstrap migrations because those older migrations expect `vet_profiles.id` and can conflict with the deployed database. Do not re-run these files against production or mix them with the legacy bootstrap history. Reconcile the baseline before using automated migration replay for a new environment.

Verification: authenticated rollback-only database test passed slot creation, consultation request, vet acceptance, accepted-patient pet access, owner rescheduling and cancellation. No temporary request or availability row was retained.
