-- Pawsage S1-6: pet tables and private pet photo storage.
-- Rule: each pet's details and photos are visible only to the pet's owner.
-- Apply with: supabase db push (or paste into the Supabase SQL editor).
-- Run AFTER 202612170001_auth_registration.sql.

-- 1. Pets table ----------------------------------------------------------

create table if not exists public.pets (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles(id) on delete cascade,
  name text not null check (char_length(btrim(name)) between 1 and 60),
  species text not null check (species in ('dog', 'cat', 'other')),
  breed text,
  sex text not null default 'unknown' check (sex in ('male', 'female', 'unknown')),
  date_of_birth date check (date_of_birth <= current_date),
  -- Photo path looks like: <owner_id>/<pet_id>/<file name>
  photo_path text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  -- A pet can only point to a photo inside its own owner/pet folder.
  constraint pets_photo_path_in_own_folder check (
    photo_path is null
    or photo_path like owner_id::text || '/' || id::text || '/%'
  )
);

create index if not exists pets_owner_id_idx on public.pets (owner_id);

-- Keep updated_at correct without the app having to set it.
create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists pets_set_updated_at on public.pets;
create trigger pets_set_updated_at
  before update on public.pets
  for each row execute procedure public.set_updated_at();

-- 2. Row level security: only the owner can touch their pets -------------

alter table public.pets enable row level security;

revoke all on public.pets from anon, authenticated;
grant select, insert, update, delete on public.pets to authenticated;

drop policy if exists "Owners can read their own pets" on public.pets;
create policy "Owners can read their own pets"
  on public.pets for select to authenticated
  using (owner_id = (select auth.uid()));

drop policy if exists "Owners can add their own pets" on public.pets;
create policy "Owners can add their own pets"
  on public.pets for insert to authenticated
  with check (
    owner_id = (select auth.uid())
    and exists (
      select 1 from public.profiles p
      where p.id = (select auth.uid()) and p.role = 'owner'
    )
  );

drop policy if exists "Owners can update their own pets" on public.pets;
create policy "Owners can update their own pets"
  on public.pets for update to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

drop policy if exists "Owners can delete their own pets" on public.pets;
create policy "Owners can delete their own pets"
  on public.pets for delete to authenticated
  using (owner_id = (select auth.uid()));

-- Note: there is no admin or vet policy on purpose.
-- Vets will get access later, only through an approved consultation.

-- 3. Private storage bucket for pet photos -------------------------------

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'pet-photos', 'pet-photos', false, 5242880,
  array['image/jpeg', 'image/png']
)
on conflict (id) do update set
  public = false,
  file_size_limit = 5242880,
  allowed_mime_types = array['image/jpeg', 'image/png'];

-- A file is allowed only if its path is <my id>/<id of one of MY pets>/<file>.
-- Note: objects.name is written in full because pets also has a column called name.
drop policy if exists "Owners upload their own pet photos" on storage.objects;
create policy "Owners upload their own pet photos"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'pet-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and exists (
      select 1 from public.pets pt
      where pt.id::text = (storage.foldername(objects.name))[2]
        and pt.owner_id = (select auth.uid())
    )
  );

drop policy if exists "Owners read their own pet photos" on storage.objects;
create policy "Owners read their own pet photos"
  on storage.objects for select to authenticated
  using (
    bucket_id = 'pet-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists "Owners replace their own pet photos" on storage.objects;
create policy "Owners replace their own pet photos"
  on storage.objects for update to authenticated
  using (
    bucket_id = 'pet-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  )
  with check (
    bucket_id = 'pet-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and exists (
      select 1 from public.pets pt
      where pt.id::text = (storage.foldername(objects.name))[2]
        and pt.owner_id = (select auth.uid())
    )
  );

drop policy if exists "Owners delete their own pet photos" on storage.objects;
create policy "Owners delete their own pet photos"
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'pet-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
