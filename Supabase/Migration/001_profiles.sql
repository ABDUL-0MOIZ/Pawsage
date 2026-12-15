-- =====================================================================
-- 001_profiles.sql
-- Enums, profiles table, auto-create profile on signup
-- =====================================================================

-- ---------- Enums ----------
create type public.user_role as enum ('owner', 'vet', 'admin');
create type public.verification_status as enum ('pending', 'approved', 'rejected');

-- ---------- Common updated_at trigger function ----------
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- ---------- profiles ----------
-- Har user (owner / vet / admin) ki ek row. id = auth.users.id
create table public.profiles (
  id           uuid primary key references auth.users (id) on delete cascade,
  role         public.user_role not null default 'owner',
  full_name    text not null default '',
  email        text not null,
  phone        text,
  consented_at timestamptz,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);

create index profiles_role_idx on public.profiles (role);

create trigger profiles_set_updated_at
before update on public.profiles
for each row execute function public.set_updated_at();

-- ---------- Signup par profile auto-create ----------
-- Flutter signUp() mein data ye format mein bhejna:
--   data: { 'full_name': ..., 'phone': ..., 'role': 'owner' | 'vet' }
-- Admin role signup se KABHI nahi milega (AA-01: Administrator access limited).
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_role public.user_role;
begin
  v_role := case
    when new.raw_user_meta_data ->> 'role' = 'vet' then 'vet'::public.user_role
    else 'owner'::public.user_role
  end;

  insert into public.profiles (id, role, full_name, email, phone, consented_at)
  values (
    new.id,
    v_role,
    coalesce(new.raw_user_meta_data ->> 'full_name', ''),
    new.email,
    new.raw_user_meta_data ->> 'phone',
    now()
  );

  return new;
end;
$$;

create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_user();
