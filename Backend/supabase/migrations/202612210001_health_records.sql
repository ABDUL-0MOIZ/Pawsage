-- Pawsage S1 health history: dated visits, treatments and doses.
-- Compatible with the existing pets(owner_id) and profiles schema.
create table if not exists public.health_records (
  id uuid primary key default gen_random_uuid(),
  pet_id uuid not null references public.pets(id) on delete cascade,
  record_type text not null check (record_type in ('visit', 'treatment', 'dose')),
  record_date date not null check (record_date >= date '2000-01-01'),
  title text not null check (char_length(btrim(title)) between 1 and 100),
  details text not null default '' check (char_length(details) <= 2000),
  source text not null default 'owner' check (source in ('owner', 'vet')),
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now()
);
create index if not exists health_records_pet_timeline_idx
  on public.health_records (pet_id, record_date desc, created_at desc);
alter table public.health_records enable row level security;
revoke all on public.health_records from anon, authenticated;
grant select, insert on public.health_records to authenticated;
drop policy if exists "Owners can read records of their pets" on public.health_records;
create policy "Owners can read records of their pets"
  on public.health_records for select to authenticated
  using (exists (
    select 1 from public.pets p
    where p.id = health_records.pet_id and p.owner_id = (select auth.uid())
  ));
drop policy if exists "Owners can add records to their pets" on public.health_records;
create policy "Owners can add records to their pets"
  on public.health_records for insert to authenticated
  with check (
    health_records.source = 'owner'
    and health_records.created_by = (select auth.uid())
    and exists (
      select 1 from public.pets p
      where p.id = health_records.pet_id and p.owner_id = (select auth.uid())
    )
  );
