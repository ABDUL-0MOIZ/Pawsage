alter table public.vaccination_records
  add column if not exists source_image_path text;
