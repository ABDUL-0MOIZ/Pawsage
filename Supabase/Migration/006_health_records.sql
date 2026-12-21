begin;
-- Pawsage S1-17: visits, treatments and doses saved for one pet.
-- Rule: only the pet's owner can read or add records. The source is always 'owner' for now.
-- Apply with: supabase db push (or paste into the Supabase SQL editor).
-- Run after 004_pets.sql and 005_vaccinations.sql.

create table public.health_records (
  id uuid primary key default gen_random_uuid(),
  pet_id uuid not null references public.pets(id) on delete cascade,
  record_type text not null check (record_type in ('visit', 'treatment', 'dose')),
  -- Date of the visit or treatment. The app stops future dates;
  -- the database does not, so a phone and server in different time zones never clash.
  record_date date not null check (record_date >= date '2000-01-01'),
  title text not null check (char_length(btrim(title)) between 1 and 100),
  details text not null default '' check (char_length(details) <= 2000),
  -- Who the information came from. 'vet' is reserved for the consultation sprint.
  source text not null default 'owner' check (source in ('owner', 'vet')),
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now()
);

-- The timeline query: one pet, newest date first.
create index if not exists health_records_pet_timeline_idx
  on public.health_records (pet_id, record_date desc, created_at desc);

alter table public.health_records enable row level security;

-- Records are history: owners can read and add, but not edit or delete.
revoke all on public.health_records from public, anon, authenticated;
grant select, insert on public.health_records to authenticated;

drop policy if exists "Owners can read records of their pets" on public.health_records;
create policy "Owners can read records of their pets"
  on public.health_records for select to authenticated
  using (
    exists (
      select 1 from public.pets p
      where p.id = health_records.pet_id
        and p.owner_id = (select auth.uid())
    )
  );

drop policy if exists "Owners can add records to their pets" on public.health_records;
create policy "Owners can add records to their pets"
  on public.health_records for insert to authenticated
  with check (
    -- An owner can only save records with source 'owner', made by themselves.
    exists (select 1 from public.profiles u where u.id = (select auth.uid()) and u.role = 'owner')
    and health_records.source = 'owner'
    and health_records.created_by = (select auth.uid())
    and exists (
      select 1 from public.pets p
      where p.id = health_records.pet_id
        and p.owner_id = (select auth.uid())
    )
  );

-- Note: no admin or vet policy on purpose. Vets get access later,
-- only through an approved consultation.

commit;

