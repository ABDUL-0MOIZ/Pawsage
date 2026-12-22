begin;

create or replace function public.sync_approved_vet_directory()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  profile_name text;
begin
  if new.verification_status = 'approved' then
    select nullif(btrim(p.full_name), '') into profile_name
    from public.profiles p where p.id = new.id;

    insert into public.vet_directory (vet_id, display_name, clinic_name)
    values (new.id, coalesce(profile_name, 'Veterinarian'), new.clinic_name)
    on conflict (vet_id) do update
      set display_name = excluded.display_name,
          clinic_name = excluded.clinic_name,
          updated_at = now();
  end if;
  return new;
end;
$$;

revoke execute on function public.sync_approved_vet_directory() from public, anon, authenticated;
drop trigger if exists sync_approved_vet_directory on public.vet_profiles;
create trigger sync_approved_vet_directory
after insert or update of verification_status, clinic_name
on public.vet_profiles
for each row execute function public.sync_approved_vet_directory();

insert into public.vet_directory (vet_id, display_name, clinic_name)
select v.id, coalesce(nullif(btrim(p.full_name), ''), 'Veterinarian'), v.clinic_name
from public.vet_profiles v
left join public.profiles p on p.id = v.id
where v.verification_status = 'approved'
on conflict (vet_id) do nothing;

commit;