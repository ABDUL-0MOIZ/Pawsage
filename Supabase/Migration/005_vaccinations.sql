-- Pawsage Sprint 1. Apply once to the existing Pawsage project.
-- Uses the existing pets table without changing pet profiles.
begin;
create table public.vaccination_records (
  id uuid primary key default gen_random_uuid(),
  pet_id uuid not null references public.pets(id) on delete cascade,
  created_by uuid not null references public.profiles(id) on delete cascade,
  vaccine_name text not null check (length(trim(vaccine_name)) between 1 and 250),
  dose_date date not null,
  next_due_date date check (next_due_date >= dose_date),
  veterinarian_name text,
  clinic_name text,
  notes text,
  record_source text not null default 'manual' check (record_source in ('manual','scanned')),
  is_owner_reported boolean not null default true check (is_owner_reported),
  created_at timestamptz not null default now()
);
create index vaccination_owner_pet_due on public.vaccination_records(created_by,pet_id,next_due_date);
alter table public.vaccination_records enable row level security;
revoke all on public.vaccination_records from public, anon, authenticated;
grant select,insert on public.vaccination_records to authenticated;
create policy read_my_pet_vaccinations on public.vaccination_records
for select to authenticated using (
  created_by = (select auth.uid()) and exists (
    select 1 from public.pets p where p.id = vaccination_records.pet_id
    and p.owner_id = (select auth.uid())
  )
);
create policy add_my_pet_vaccinations on public.vaccination_records
for insert to authenticated with check (
  created_by = (select auth.uid()) and exists (
    select 1 from public.pets p join public.profiles u on u.id = p.owner_id
    where p.id = vaccination_records.pet_id and p.owner_id = (select auth.uid())
    and u.role = 'owner'
  )
);
commit;

