-- =====================================================================
-- 003_rls_policies.sql
-- Row Level Security + role protection + private storage bucket
-- =====================================================================

-- ---------- Helper functions ----------
create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'admin'
  );
$$;

-- ---------- Protection triggers ----------
-- User apna role khud change nahi kar sakta (owner -> admin attack band)
create or replace function public.protect_profile_role()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- auth.uid() null = SQL Editor / service role, allowed
  if auth.uid() is not null and not public.is_admin() then
    new.role = old.role;
  end if;
  return new;
end;
$$;

create trigger profiles_protect_role
before update on public.profiles
for each row execute function public.protect_profile_role();

-- Vet apna verification_status khud approve nahi kar sakta
create or replace function public.protect_vet_verification()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is not null and not public.is_admin() then
    new.verification_status = old.verification_status;
    new.rejection_reason    = old.rejection_reason;
    new.reviewed_by         = old.reviewed_by;
    new.reviewed_at         = old.reviewed_at;
  end if;
  return new;
end;
$$;

create trigger vet_profiles_protect_verification
before update on public.vet_profiles
for each row execute function public.protect_vet_verification();

-- ---------- Enable RLS ----------
alter table public.profiles      enable row level security;
alter table public.vet_profiles  enable row level security;
alter table public.vet_documents enable row level security;

-- ---------- profiles policies ----------
create policy "profiles: read own"
on public.profiles for select to authenticated
using (id = auth.uid());

create policy "profiles: admin read all"
on public.profiles for select to authenticated
using (public.is_admin());

create policy "profiles: update own"
on public.profiles for update to authenticated
using (id = auth.uid())
with check (id = auth.uid());

-- ---------- vet_profiles policies ----------
create policy "vet_profiles: read own"
on public.vet_profiles for select to authenticated
using (user_id = auth.uid());

create policy "vet_profiles: admin read all"
on public.vet_profiles for select to authenticated
using (public.is_admin());

-- Owners sirf APPROVED vets dekh sakte hain (booking ke liye)
create policy "vet_profiles: read approved"
on public.vet_profiles for select to authenticated
using (verification_status = 'approved');

create policy "vet_profiles: insert own (pending only)"
on public.vet_profiles for insert to authenticated
with check (
  user_id = auth.uid()
  and verification_status = 'pending'
  and exists (
    select 1 from public.profiles p
    where p.id = auth.uid() and p.role = 'vet'
  )
);

create policy "vet_profiles: update own"
on public.vet_profiles for update to authenticated
using (user_id = auth.uid())
with check (user_id = auth.uid());

create policy "vet_profiles: admin update"
on public.vet_profiles for update to authenticated
using (public.is_admin())
with check (public.is_admin());

-- ---------- vet_documents policies ----------
create policy "vet_documents: read own"
on public.vet_documents for select to authenticated
using (vet_id = auth.uid());

create policy "vet_documents: admin read all"
on public.vet_documents for select to authenticated
using (public.is_admin());

create policy "vet_documents: insert own"
on public.vet_documents for insert to authenticated
with check (vet_id = auth.uid());

create policy "vet_documents: delete own"
on public.vet_documents for delete to authenticated
using (vet_id = auth.uid());

-- ---------- Storage: private bucket ----------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'vet-documents',
  'vet-documents',
  false,
  5242880, -- 5 MB
  array['application/pdf', 'image/jpeg', 'image/png']
)
on conflict (id) do nothing;

-- File path hamesha '<user_id>/filename' hoga
create policy "vet-documents: upload to own folder"
on storage.objects for insert to authenticated
with check (
  bucket_id = 'vet-documents'
  and (storage.foldername(name))[1] = auth.uid()::text
);

create policy "vet-documents: read own"
on storage.objects for select to authenticated
using (
  bucket_id = 'vet-documents'
  and (storage.foldername(name))[1] = auth.uid()::text
);

create policy "vet-documents: admin read all"
on storage.objects for select to authenticated
using (bucket_id = 'vet-documents' and public.is_admin());

create policy "vet-documents: delete own"
on storage.objects for delete to authenticated
using (
  bucket_id = 'vet-documents'
  and (storage.foldername(name))[1] = auth.uid()::text
);
