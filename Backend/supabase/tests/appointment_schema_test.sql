-- Run after migration in test DB. Structural smoke tests; role behavior needs seeded users.
begin;
do $$ begin
 if to_regclass('public.vet_availability_slots') is null then raise exception 'Missing availability table'; end if;
 if not exists(select 1 from pg_class where oid='public.vet_availability_slots'::regclass and relrowsecurity) then raise exception 'Missing RLS'; end if;
 if not exists(select 1 from pg_indexes where schemaname='public' and indexname='appointment_one_accepted_slot') then raise exception 'Missing unique booking index'; end if;
 if not exists(select 1 from pg_trigger where tgrelid='public.consultation_requests'::regclass and tgname='guard_consultation_request_update' and not tgisinternal) then raise exception 'Missing update guard'; end if;
 if has_function_privilege('anon','public.appointment_change(uuid,text,timestamptz)','EXECUTE') then raise exception 'Anonymous mutation allowed'; end if;
end $$;
rollback;
