begin;

create table public.vet_directory (
  vet_id uuid primary key references public.vet_profiles(id) on delete cascade,
  display_name text not null check (char_length(btrim(display_name)) between 1 and 150),
  clinic_name text,
  specialization text,
  latitude double precision check (latitude is null or latitude between -90 and 90),
  longitude double precision check (longitude is null or longitude between -180 and 180),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint vet_directory_location_pair check ((latitude is null) = (longitude is null))
);
alter table public.vet_directory enable row level security;
revoke all on public.vet_directory from anon, public;
grant select, insert, update on public.vet_directory to authenticated;

create policy "Approved vets are discoverable"
on public.vet_directory for select to authenticated
using (exists (
  select 1 from public.vet_profiles v
  where v.id = vet_id and v.verification_status = 'approved'
));
create policy "Approved vets manage their listing"
on public.vet_directory for all to authenticated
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

create table public.consultation_requests (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  vet_id uuid not null references public.vet_profiles(id) on delete cascade,
  pet_id uuid not null references public.pets(id) on delete cascade,
  reason text not null check (char_length(btrim(reason)) between 1 and 500),
  status text not null default 'pending'
    check (status in ('pending','accepted','declined','cancelled','completed')),
  appointment_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index consultation_requests_owner_created_idx
  on public.consultation_requests(owner_id, created_at desc);
create index consultation_requests_vet_created_idx
  on public.consultation_requests(vet_id, created_at desc);
create index consultation_requests_pet_idx
  on public.consultation_requests(pet_id);
create index consultation_requests_upcoming_idx
  on public.consultation_requests(owner_id, appointment_at)
  where status = 'accepted' and appointment_at is not null;
create unique index one_pending_consultation_per_pet_vet
  on public.consultation_requests(owner_id, vet_id, pet_id)
  where status = 'pending';

alter table public.consultation_requests enable row level security;
revoke all on public.consultation_requests from anon, public;
grant select on public.consultation_requests to authenticated;
grant insert (vet_id, pet_id, reason) on public.consultation_requests to authenticated;
grant update (status, appointment_at) on public.consultation_requests to authenticated;

create policy "Owners and assigned vets read consultation requests"
on public.consultation_requests for select to authenticated
using (
  owner_id = (select auth.uid())
  or (
    vet_id = (select auth.uid())
    and exists (select 1 from public.vet_profiles v
                where v.id = vet_id and v.verification_status = 'approved')
  )
);
create policy "Owners request consultations for their pets"
on public.consultation_requests for insert to authenticated
with check (
  owner_id = (select auth.uid())
  and status = 'pending'
  and appointment_at is null
  and exists (select 1 from public.profiles p
              where p.id = (select auth.uid()) and p.role = 'owner')
  and exists (select 1 from public.pets p
              where p.id = pet_id and p.owner_id = (select auth.uid()))
  and exists (select 1 from public.vet_profiles v
              where v.id = vet_id and v.verification_status = 'approved')
);

create function public.guard_consultation_request_update()
returns trigger language plpgsql security invoker set search_path = public
as $$
begin
  new.updated_at := now();
  if auth.uid() = old.owner_id then
    if new.owner_id is distinct from old.owner_id
      or new.vet_id is distinct from old.vet_id
      or new.pet_id is distinct from old.pet_id
      or new.reason is distinct from old.reason
      or new.appointment_at is distinct from old.appointment_at
      or new.status <> 'cancelled'
      or old.status not in ('pending','accepted') then
      raise exception 'Owners may only cancel their own pending or accepted requests';
    end if;
  elsif auth.uid() = old.vet_id then
    if new.owner_id is distinct from old.owner_id
      or new.vet_id is distinct from old.vet_id
      or new.pet_id is distinct from old.pet_id
      or new.reason is distinct from old.reason
      or new.status not in ('accepted','declined','completed')
      or old.status not in ('pending','accepted')
      or (new.status = 'accepted' and new.appointment_at is null) then
      raise exception 'Vets may only accept, decline, or complete assigned requests';
    end if;
  else
    raise exception 'Not allowed to update this consultation request';
  end if;
  return new;
end;
$$;
create trigger guard_consultation_request_update
before update on public.consultation_requests
for each row execute function public.guard_consultation_request_update();

create policy "Owners cancel their own consultation requests"
on public.consultation_requests for update to authenticated
using (owner_id = (select auth.uid()))
with check (owner_id = (select auth.uid()) and status = 'cancelled');
create policy "Vets update assigned consultation requests"
on public.consultation_requests for update to authenticated
using (
  vet_id = (select auth.uid())
  and exists (select 1 from public.vet_profiles v
              where v.id = vet_id and v.verification_status = 'approved')
)
with check (
  vet_id = (select auth.uid())
  and status in ('accepted','declined','completed')
  and exists (select 1 from public.vet_profiles v
              where v.id = vet_id and v.verification_status = 'approved')
);
commit;
