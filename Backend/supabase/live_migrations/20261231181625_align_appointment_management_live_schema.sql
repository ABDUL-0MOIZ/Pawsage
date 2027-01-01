-- Compatibility migration for the deployed Pawsage schema (vet_profiles.user_id).
-- Existing consultation requests, policies, and pet/clinic tables are preserved.
alter table public.consultation_requests
  add column if not exists appointment_at timestamptz;
alter table public.consultation_requests
  add column if not exists updated_at timestamptz not null default now();

create table if not exists public.vet_availability_slots (
  vet_id uuid not null references public.profiles(id) on delete cascade,
  starts_at timestamptz not null,
  primary key (vet_id, starts_at),
  check (mod(extract(epoch from starts_at)::numeric, 1800) = 0)
);

alter table public.vet_availability_slots enable row level security;
revoke all on public.vet_availability_slots from public, anon, authenticated;
grant select on public.vet_availability_slots to authenticated;

create or replace function public.appointment_vet_approved(p_id uuid)
returns boolean
language sql stable security invoker set search_path = ''
as $$
  select auth.uid() is not null and exists (
    select 1
    from public.vet_profiles v
    where v.user_id = p_id
      and v.verification_status = 'approved'
  );
$$;

revoke all on function public.appointment_vet_approved(uuid) from public, anon;
grant execute on function public.appointment_vet_approved(uuid) to authenticated;

create policy appointment_slots_read
on public.vet_availability_slots for select to authenticated
using (public.appointment_vet_approved(vet_id));

create unique index if not exists appointment_one_accepted_slot
on public.consultation_requests(vet_id, appointment_at)
where status = 'accepted' and appointment_at is not null;

create or replace function public.appointment_set_slot(
  p_start timestamptz,
  p_add boolean
)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  u uuid := auth.uid();
begin
  if u is null or not public.appointment_vet_approved(u) then
    raise exception 'Approved veterinarian required';
  end if;
  if p_start is null or p_add is null then
    raise exception 'Slot and action required';
  end if;

  perform pg_advisory_xact_lock(hashtextextended(u::text, 0));

  if p_add then
    if p_start <= now() or p_start > now() + interval '365 days' then
      raise exception 'Choose a future slot within one year';
    end if;
    insert into public.vet_availability_slots(vet_id, starts_at)
    values (u, p_start)
    on conflict do nothing;
  else
    if exists (
      select 1 from public.consultation_requests
      where vet_id = u and appointment_at = p_start and status = 'accepted'
    ) then
      raise exception 'Slot is booked';
    end if;
    delete from public.vet_availability_slots
    where vet_id = u and starts_at = p_start;
  end if;
end;
$$;

revoke all on function public.appointment_set_slot(timestamptz, boolean) from public, anon;
grant execute on function public.appointment_set_slot(timestamptz, boolean) to authenticated;

create or replace function public.appointment_open_slots(p_vet uuid)
returns table(starts_at timestamptz)
language sql stable security definer set search_path = ''
as $$
  select s.starts_at
  from public.vet_availability_slots s
  where auth.uid() is not null
    and public.appointment_vet_approved(p_vet)
    and s.vet_id = p_vet
    and s.starts_at > now()
    and not exists (
      select 1 from public.consultation_requests r
      where r.vet_id = p_vet
        and r.appointment_at = s.starts_at
        and r.status = 'accepted'
    )
  order by s.starts_at;
$$;

revoke all on function public.appointment_open_slots(uuid) from public, anon;
grant execute on function public.appointment_open_slots(uuid) to authenticated;

create or replace function public.guard_consultation_request_update()
returns trigger
language plpgsql security invoker set search_path = ''
as $$
declare
  u uuid := auth.uid();
begin
  if u is null then
    raise exception 'Sign in required';
  end if;

  if new.id is distinct from old.id
    or new.owner_id is distinct from old.owner_id
    or new.vet_id is distinct from old.vet_id
    or new.pet_id is distinct from old.pet_id
    or new.reason is distinct from old.reason
    or new.created_at is distinct from old.created_at then
    raise exception 'Request identity cannot change';
  end if;

  perform pg_advisory_xact_lock(hashtextextended(old.vet_id::text, 0));

  if u = old.owner_id then
    if not (
      (old.status in ('pending', 'accepted')
        and new.status = 'cancelled'
        and new.appointment_at is not distinct from old.appointment_at)
      or
      (old.status = 'accepted'
        and new.status = 'accepted'
        and old.appointment_at > now()
        and new.appointment_at is distinct from old.appointment_at)
    ) then
      raise exception 'Owner action not allowed';
    end if;
  elsif u = old.vet_id and public.appointment_vet_approved(u) then
    if not (
      (old.status = 'pending' and new.status in ('accepted', 'declined'))
      or
      (old.status = 'accepted'
        and new.status in ('accepted', 'cancelled', 'completed'))
    ) then
      raise exception 'Invalid appointment transition';
    end if;
  else
    raise exception 'Not allowed';
  end if;

  if new.status = 'accepted' then
    if not public.appointment_vet_approved(old.vet_id)
      or new.appointment_at is null
      or new.appointment_at <= now()
      or not exists (
        select 1 from public.vet_availability_slots s
        where s.vet_id = old.vet_id
          and s.starts_at = new.appointment_at
      ) then
      raise exception 'Choose an available future slot';
    end if;
  elsif new.appointment_at is distinct from old.appointment_at then
    raise exception 'Time can only change when accepting or rescheduling';
  end if;

  new.updated_at := now();
  return new;
end;
$$;

create trigger guard_consultation_request_update
before update on public.consultation_requests
for each row execute function public.guard_consultation_request_update();

create or replace function public.appointment_change(
  p_id uuid,
  p_status text,
  p_start timestamptz default null
)
returns void
language plpgsql security invoker set search_path = ''
as $$
declare
  r public.consultation_requests%rowtype;
begin
  select * into r
  from public.consultation_requests
  where id = p_id
    and (owner_id = auth.uid() or vet_id = auth.uid())
  for update;

  if not found then
    raise exception 'Appointment not found';
  end if;
  if p_status is null then
    raise exception 'Status required';
  end if;

  update public.consultation_requests
  set status = p_status,
      appointment_at = case
        when p_status = 'accepted' then p_start
        else r.appointment_at
      end
  where id = p_id;
end;
$$;

revoke all on function public.appointment_change(uuid, text, timestamptz) from public, anon;
grant execute on function public.appointment_change(uuid, text, timestamptz) to authenticated;


-- Existing consultation SELECT and INSERT policies are retained. Only status/time may be updated.
grant update (status, appointment_at) on public.consultation_requests to authenticated;
create policy appointment_participants_update
on public.consultation_requests for update to authenticated
using (owner_id = (select auth.uid()) or (vet_id = (select auth.uid()) and public.appointment_vet_approved(vet_id)))
with check (owner_id = (select auth.uid()) or (vet_id = (select auth.uid()) and public.appointment_vet_approved(vet_id)));

revoke all on function public.guard_consultation_request_update() from public, anon, authenticated;

-- Preserve current Realtime publication membership; add only consultations.
do $$
begin
  if not exists (select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='consultation_requests') then
    alter publication supabase_realtime add table public.consultation_requests;
  end if;
end $$;
