-- Private pet photo storage for the existing pets.image_url column.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('pet-photos', 'pet-photos', false, 5242880,
        array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

drop policy if exists "Owners can upload pet photos" on storage.objects;
create policy "Owners can upload pet photos"
on storage.objects for insert to authenticated
with check (
  bucket_id = 'pet-photos'
  and (storage.foldername(name))[1] = (select auth.uid())::text
  and exists (select 1 from public.profiles p
              where p.id = (select auth.uid()) and p.role = 'owner')
);

drop policy if exists "Owners can view pet photos" on storage.objects;
create policy "Owners can view pet photos"
on storage.objects for select to authenticated
using (
  bucket_id = 'pet-photos'
  and (storage.foldername(name))[1] = (select auth.uid())::text
);

drop policy if exists "Owners can delete pet photos" on storage.objects;
create policy "Owners can delete pet photos"
on storage.objects for delete to authenticated
using (
  bucket_id = 'pet-photos'
  and (storage.foldername(name))[1] = (select auth.uid())::text
);
