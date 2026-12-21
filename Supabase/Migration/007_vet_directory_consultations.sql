begin;
create table public.vet_directory (
 vet_id uuid primary key references public.vet_profiles(user_id) on delete cascade,
 display_name text not null check(length(trim(display_name)) between 1 and 150),
 specialization text check(length(trim(specialization)) between 1 and 80),
 latitude double precision check(latitude between -90 and 90),
 longitude double precision check(longitude between -180 and 180),
 check ((latitude is null) = (longitude is null))
);
insert into public.vet_directory(vet_id, display_name)
select v.user_id,left(trim(p.full_name),150) from public.vet_profiles v join public.profiles p on p.id=v.user_id
where v.verification_status='approved' and length(trim(p.full_name))>0;
alter table public.vet_directory enable row level security;
revoke all on public.vet_directory from anon,authenticated,public;
grant select,insert,update on public.vet_directory to authenticated;
create policy approved_directory on public.vet_directory for select to authenticated using
(exists(select 1 from public.vet_profiles v where v.user_id=vet_id and v.verification_status='approved'));
create policy own_listing on public.vet_directory for insert to authenticated with check
(vet_id=(select auth.uid()) and exists(select 1 from public.vet_profiles v where v.user_id=vet_id and v.verification_status='approved'));
create policy edit_listing on public.vet_directory for update to authenticated using (vet_id=(select auth.uid())) with check
(vet_id=(select auth.uid()) and exists(select 1 from public.vet_profiles v where v.user_id=vet_id and v.verification_status='approved'));

create table public.consultation_requests (
 id uuid primary key default gen_random_uuid(),
 owner_id uuid not null default auth.uid() references public.profiles(id),
 vet_id uuid not null references public.vet_profiles(user_id),
 pet_id uuid not null references public.pets(id),
 reason text not null check(length(trim(reason)) between 1 and 500),
 status text not null default 'pending' check(status in ('pending','accepted','declined','cancelled','completed')),
 created_at timestamptz not null default now()
);
create unique index one_pending_consultation on public.consultation_requests(owner_id,vet_id,pet_id) where status='pending';
create index consultation_vet on public.consultation_requests(vet_id,created_at desc);
create index consultation_pet on public.consultation_requests(pet_id);
create index consultation_owner on public.consultation_requests(owner_id,created_at desc);
alter table public.consultation_requests enable row level security;
revoke all on public.consultation_requests from public,anon,authenticated;
grant select,insert(vet_id,pet_id,reason) on public.consultation_requests to authenticated;
create policy read_requests on public.consultation_requests for select to authenticated using
(owner_id=(select auth.uid()) or (vet_id=(select auth.uid()) and exists(select 1 from public.vet_profiles v where v.user_id=vet_id and v.verification_status='approved')));
create policy send_request on public.consultation_requests for insert to authenticated with check
(owner_id=(select auth.uid()) and status='pending'
and exists(select 1 from public.profiles u where u.id=(select auth.uid()) and u.role='owner')
and exists(select 1 from public.pets p where p.id=pet_id and p.owner_id=(select auth.uid()))
and exists(select 1 from public.vet_profiles v where v.user_id=vet_id and v.verification_status='approved'));
commit;
