-- Pet profiles and owner-reported vaccination records.
create table if not exists public.pets (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles(id) on delete cascade,
  name text not null check (char_length(trim(name)) between 1 and 80),
  species text not null check (species in ('dog', 'cat', 'bird', 'rabbit', 'other')),
  breed text,
  date_of_birth date,
  gender text check (gender in ('male', 'female', 'unknown')),
  weight_kg numeric(7,2) check (weight_kg is null or weight_kg > 0),
  image_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists pets_owner_id_idx on public.pets(owner_id);

create table if not exists public.vaccination_records (
  id uuid primary key default gen_random_uuid(),
  pet_id uuid not null references public.pets(id) on delete cascade,
  vaccine_name text not null check (char_length(trim(vaccine_name)) between 1 and 120),
  dose_date date not null,
  next_due_date date,
  veterinarian_name text,
  clinic_name text,
  notes text,
  record_source text not null default 'manual'
    check (record_source in ('manual', 'scanned')),
  is_owner_reported boolean not null default true,
  created_by uuid not null references public.profiles(id) on delete restrict,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint vaccination_due_date_after_dose
    check (next_due_date is null or next_due_date >= dose_date)
);

create index if not exists vaccination_records_pet_id_idx
  on public.vaccination_records(pet_id);
create index if not exists vaccination_records_next_due_date_idx
  on public.vaccination_records(next_due_date)
  where next_due_date is not null;

alter table public.pets enable row level security;
alter table public.vaccination_records enable row level security;

drop policy if exists "Owners can view their pets" on public.pets;
create policy "Owners can view their pets"
  on public.pets for select to authenticated
  using (owner_id = (select auth.uid()));

drop policy if exists "Owners can add their pets" on public.pets;
create policy "Owners can add their pets"
  on public.pets for insert to authenticated
  with check (owner_id = (select auth.uid()));

drop policy if exists "Owners can update their pets" on public.pets;
create policy "Owners can update their pets"
  on public.pets for update to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

drop policy if exists "Owners can delete their pets" on public.pets;
create policy "Owners can delete their pets"
  on public.pets for delete to authenticated
  using (owner_id = (select auth.uid()));

drop policy if exists "Owners can view vaccinations for their pets" on public.vaccination_records;
create policy "Owners can view vaccinations for their pets"
  on public.vaccination_records for select to authenticated
  using (exists (
    select 1 from public.pets p
    where p.id = pet_id and p.owner_id = (select auth.uid())
  ));

drop policy if exists "Owners can add vaccinations for their pets" on public.vaccination_records;
create policy "Owners can add vaccinations for their pets"
  on public.vaccination_records for insert to authenticated
  with check (
    created_by = (select auth.uid())
    and exists (
      select 1 from public.pets p
      where p.id = pet_id and p.owner_id = (select auth.uid())
    )
  );

drop policy if exists "Owners can update vaccinations for their pets" on public.vaccination_records;
create policy "Owners can update vaccinations for their pets"
  on public.vaccination_records for update to authenticated
  using (exists (
    select 1 from public.pets p
    where p.id = pet_id and p.owner_id = (select auth.uid())
  ))
  with check (
    created_by = (select auth.uid())
    and exists (
      select 1 from public.pets p
      where p.id = pet_id and p.owner_id = (select auth.uid())
    )
  );

drop policy if exists "Owners can delete vaccinations for their pets" on public.vaccination_records;
create policy "Owners can delete vaccinations for their pets"
  on public.vaccination_records for delete to authenticated
  using (exists (
    select 1 from public.pets p
    where p.id = pet_id and p.owner_id = (select auth.uid())
  ));

grant select, insert, update, delete on public.pets to authenticated;
grant select, insert, update, delete on public.vaccination_records to authenticated;
revoke all on public.pets, public.vaccination_records from anon;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'vaccination-cards', 'vaccination-cards', false, 10485760,
  array['image/jpeg', 'image/png', 'image/webp', 'application/pdf']
)
on conflict (id) do update set
  public = false,
  file_size_limit = 10485760,
  allowed_mime_types = array['image/jpeg', 'image/png', 'image/webp', 'application/pdf'];

drop policy if exists "Owners upload their vaccination cards" on storage.objects;
create policy "Owners upload their vaccination cards"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'vaccination-cards'
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and exists (
      select 1 from public.pets p
      where p.id::text = (storage.foldername(name))[2]
        and p.owner_id = (select auth.uid())
    )
  );

drop policy if exists "Owners read their vaccination cards" on storage.objects;
create policy "Owners read their vaccination cards"
  on storage.objects for select to authenticated
  using (
    bucket_id = 'vaccination-cards'
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and exists (
      select 1 from public.pets p
      where p.id::text = (storage.foldername(name))[2]
        and p.owner_id = (select auth.uid())
    )
  );

drop policy if exists "Owners delete their vaccination cards" on storage.objects;
create policy "Owners delete their vaccination cards"
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'vaccination-cards'
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and exists (
      select 1 from public.pets p
      where p.id::text = (storage.foldername(name))[2]
        and p.owner_id = (select auth.uid())
    )
  );
