-- Prevent duplicate vaccination doses for the same pet, normalized vaccine
-- name and dose date. The advisory lock makes the check safe under concurrency.
create or replace function public.prevent_duplicate_vaccination_record()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  perform pg_advisory_xact_lock(
    hashtextextended(
      concat_ws(
        '|',
        new.pet_id::text,
        lower(regexp_replace(trim(new.vaccine_name), '\\s+', ' ', 'g')),
        new.dose_date::text
      ),
      0
    )
  );

  if exists (
    select 1
    from public.vaccination_records existing
    where existing.pet_id = new.pet_id
      and lower(regexp_replace(trim(existing.vaccine_name), '\\s+', ' ', 'g')) =
          lower(regexp_replace(trim(new.vaccine_name), '\\s+', ' ', 'g'))
      and existing.dose_date = new.dose_date
      and existing.id is distinct from new.id
  ) then
    raise exception using
      errcode = '23505',
      message = 'A vaccination record already exists for this pet, vaccine and dose date.';
  end if;

  return new;
end;
$$;

drop trigger if exists prevent_duplicate_vaccination_record
on public.vaccination_records;

create trigger prevent_duplicate_vaccination_record
before insert or update of pet_id, vaccine_name, dose_date
on public.vaccination_records
for each row
execute function public.prevent_duplicate_vaccination_record();
