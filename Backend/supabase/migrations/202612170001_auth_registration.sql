-- Pawsage auth and staged veterinarian registration.
-- Apply with: supabase db push (or paste into the Supabase SQL editor).

create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null,
  full_name text not null,
  phone text not null,
  role text not null default 'owner' check (role in ('owner', 'vet', 'admin')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.vet_profiles (
  id uuid primary key references public.profiles(id) on delete cascade,
  clinic_name text not null,
  degree text not null,
  university text not null,
  graduation_year integer not null check (graduation_year between 1950 and 2100),
  license_number text not null,
  license_authority text not null,
  document_paths text[] not null check (cardinality(document_paths) between 1 and 5),
  verification_status text not null default 'pending'
    check (verification_status in ('pending', 'approved', 'rejected')),
  reviewed_by uuid references public.profiles(id),
  reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  unique (license_authority, license_number)
);

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  requested_role text;
begin
  requested_role := coalesce(new.raw_user_meta_data ->> 'requested_role', 'owner');
  if requested_role not in ('owner', 'vet') then
    requested_role := 'owner';
  end if;

  insert into public.profiles (id, email, full_name, phone, role)
  values (
    new.id,
    coalesce(new.email, ''),
    coalesce(new.raw_user_meta_data ->> 'full_name', ''),
    coalesce(new.raw_user_meta_data ->> 'phone', ''),
    requested_role
  );

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

alter table public.profiles enable row level security;
alter table public.vet_profiles enable row level security;

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.profiles p
    where p.id = (select auth.uid()) and p.role = 'admin'
  );
$$;
revoke all on function public.is_admin() from public, anon;
grant execute on function public.is_admin() to authenticated;

drop policy if exists "Users can read their own profile" on public.profiles;
create policy "Users can read their own profile"
  on public.profiles for select to authenticated
  using (id = (select auth.uid()));

drop policy if exists "Admins can review profiles" on public.profiles;
create policy "Admins can review profiles"
  on public.profiles for select to authenticated
  using (public.is_admin());

drop policy if exists "Users can read their own vet application" on public.vet_profiles;
create policy "Users can read their own vet application"
  on public.vet_profiles for select to authenticated
  using (id = (select auth.uid()));

drop policy if exists "Admins can review vet applications" on public.vet_profiles;
create policy "Admins can review vet applications"
  on public.vet_profiles for select to authenticated
  using (public.is_admin());

drop policy if exists "Vets can submit their own application" on public.vet_profiles;
create policy "Vets can submit their own application"
  on public.vet_profiles for insert to authenticated
  with check (
    id = (select auth.uid())
    and verification_status = 'pending'
    and reviewed_by is null
    and reviewed_at is null
    and exists (
      select 1 from public.profiles p
      where p.id = (select auth.uid()) and p.role = 'vet'
    )
  );

-- All direct writes to application status are withheld from mobile clients.
revoke insert, update, delete on public.profiles from anon, authenticated;
grant select on public.profiles to authenticated;
revoke insert, update, delete on public.vet_profiles from anon, authenticated;
grant select, insert on public.vet_profiles to authenticated;

create or replace function public.review_vet_application(
  vet_user_id uuid,
  decision text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.is_admin() then
    raise exception 'Only admins can review veterinarian applications'
      using errcode = '42501';
  end if;
  if decision not in ('approved', 'rejected') then
    raise exception 'Decision must be approved or rejected'
      using errcode = '22023';
  end if;

  update public.vet_profiles
  set verification_status = decision,
      reviewed_by = (select auth.uid()),
      reviewed_at = now()
  where id = vet_user_id and verification_status = 'pending';

  if not found then
    raise exception 'Pending veterinarian application was not found'
      using errcode = 'P0002';
  end if;
end;
$$;
revoke all on function public.review_vet_application(uuid, text) from public, anon;
grant execute on function public.review_vet_application(uuid, text) to authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'vet-documents', 'vet-documents', false, 5242880,
  array['application/pdf', 'image/jpeg', 'image/png']
)
on conflict (id) do update set
  public = false,
  file_size_limit = 5242880,
  allowed_mime_types = array['application/pdf', 'image/jpeg', 'image/png'];

drop policy if exists "Vets upload their own documents" on storage.objects;
create policy "Vets upload their own documents"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'vet-documents'
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and exists (
      select 1 from public.profiles p
      where p.id = (select auth.uid()) and p.role = 'vet'
    )
  );

drop policy if exists "Vets read their own documents" on storage.objects;
create policy "Vets read their own documents"
  on storage.objects for select to authenticated
  using (
    bucket_id = 'vet-documents'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists "Admins can review vet documents" on storage.objects;
create policy "Admins can review vet documents"
  on storage.objects for select to authenticated
  using (
    bucket_id = 'vet-documents'
    and public.is_admin()
  );

drop policy if exists "Vets delete their own documents" on storage.objects;
create policy "Vets delete their own documents"
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'vet-documents'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

-- Admin review is performed through trusted Supabase dashboard/service role.
-- Never put the service-role key in the Flutter app.
