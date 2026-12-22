begin;
drop policy if exists "Approved vets manage their listing" on public.vet_directory;
create policy "Approved vets insert their listing"
on public.vet_directory for insert to authenticated
with check (
  vet_id = (select auth.uid())
  and exists (select 1 from public.vet_profiles v
              where v.id = vet_id and v.verification_status = 'approved')
);
create policy "Approved vets update their listing"
on public.vet_directory for update to authenticated
using (
  vet_id = (select auth.uid())
  and exists (select 1 from public.vet_profiles v
              where v.id = vet_id and v.verification_status = 'approved')
)
with check (
  vet_id = (select auth.uid())
  and exists (select 1 from public.vet_profiles v
              where v.id = vet_id and v.verification_status = 'approved')
);

drop policy if exists "Owners cancel their own consultation requests" on public.consultation_requests;
drop policy if exists "Vets update assigned consultation requests" on public.consultation_requests;
create policy "Owners and assigned vets update consultation requests"
on public.consultation_requests for update to authenticated
using (
  owner_id = (select auth.uid())
  or (
    vet_id = (select auth.uid())
    and exists (select 1 from public.vet_profiles v
                where v.id = vet_id and v.verification_status = 'approved')
  )
)
with check (
  (owner_id = (select auth.uid()) and status = 'cancelled')
  or (
    vet_id = (select auth.uid())
    and status in ('accepted','declined','completed')
    and exists (select 1 from public.vet_profiles v
                where v.id = vet_id and v.verification_status = 'approved')
  )
);
commit;
