-- Break the existing pets / consultation_requests recursive RLS dependency.
-- The authorization predicate is unchanged: the caller must own the pet.
create schema appointment_security;
revoke all on schema appointment_security from public, anon, authenticated;
grant usage on schema appointment_security to authenticated;
create function appointment_security.owns_pet(p_pet_id uuid)
returns boolean
language sql stable security definer set search_path = ''
as $fn$
  select auth.uid() is not null and exists (
    select 1 from public.pets p
    where p.id = p_pet_id and p.owner_id = auth.uid()
  );
$fn$;
revoke all on function appointment_security.owns_pet(uuid) from public, anon, authenticated;
grant execute on function appointment_security.owns_pet(uuid) to authenticated;
alter policy send_request on public.consultation_requests
with check (
  owner_id = (select auth.uid())
  and status = 'pending'
  and appointment_at is null
  and exists (select 1 from public.profiles u where u.id = (select auth.uid()) and u.role = 'owner')
  and appointment_security.owns_pet(pet_id)
  and exists (select 1 from public.vet_profiles v where v.user_id = consultation_requests.vet_id and v.verification_status = 'approved')
);
