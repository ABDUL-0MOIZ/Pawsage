-- Trigger-only functions should not be callable through the public API.
revoke all on function public.handle_new_user() from public, anon, authenticated;
revoke all on function public.rls_auto_enable() from public, anon, authenticated;

create index if not exists vaccination_records_created_by_idx
  on public.vaccination_records(created_by);
create index if not exists vet_profiles_reviewed_by_idx
  on public.vet_profiles(reviewed_by);

create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;
revoke all on function public.set_updated_at() from public, anon, authenticated;

drop trigger if exists set_profiles_updated_at on public.profiles;
create trigger set_profiles_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();

drop trigger if exists set_pets_updated_at on public.pets;
create trigger set_pets_updated_at
  before update on public.pets
  for each row execute function public.set_updated_at();

drop trigger if exists set_vaccination_records_updated_at on public.vaccination_records;
create trigger set_vaccination_records_updated_at
  before update on public.vaccination_records
  for each row execute function public.set_updated_at();
