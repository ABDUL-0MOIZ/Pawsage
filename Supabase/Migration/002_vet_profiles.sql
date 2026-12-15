-- =====================================================================
-- 002_vet_profiles.sql
-- Vet ki professional details + degree/license documents
-- =====================================================================

create type public.vet_doc_type as enum ('degree', 'license', 'clinic_registration');

-- ---------- vet_profiles ----------
create table public.vet_profiles (
  user_id             uuid primary key references public.profiles (id) on delete cascade,

  -- Education
  degree_name         text not null,            -- e.g. DVM
  university          text not null,

  -- License
  license_number      text not null unique,
  license_authority   text not null,            -- e.g. PVMC
  license_expiry      date not null,

  -- Clinic
  clinic_name         text not null,
  clinic_city         text not null,
  clinic_address      text not null,
  experience_years    int  not null default 0 check (experience_years >= 0),

  -- Admin verification
  verification_status public.verification_status not null default 'pending',
  rejection_reason    text,
  reviewed_by         uuid references public.profiles (id),
  reviewed_at         timestamptz,

  created_at          timestamptz not null default now(),
  updated_at          timestamptz not null default now()
);

create index vet_profiles_status_idx on public.vet_profiles (verification_status);
create index vet_profiles_city_idx   on public.vet_profiles (clinic_city);

create trigger vet_profiles_set_updated_at
before update on public.vet_profiles
for each row execute function public.set_updated_at();

-- ---------- vet_documents ----------
-- file_path = Storage path, e.g. '<user_id>/degree_1699999999.pdf'
create table public.vet_documents (
  id          uuid primary key default gen_random_uuid(),
  vet_id      uuid not null references public.vet_profiles (user_id) on delete cascade,
  doc_type    public.vet_doc_type not null,
  file_path   text not null,
  created_at  timestamptz not null default now()
);

create index vet_documents_vet_idx on public.vet_documents (vet_id);
