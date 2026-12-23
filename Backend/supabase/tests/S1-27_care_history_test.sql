-- S1-27: Test the full care history (HR-01, HR-02).
-- Checks the order and the source of every entry, the detail of one entry,
-- and that the same order comes back when the app is reopened.
--
-- HOW TO RUN: paste this whole file in the Supabase SQL Editor and press Run.
-- You will see a table. Every row must say PASS.
-- Nothing is saved: the fake user and data are rolled back automatically.
-- Run it AFTER the three migrations (auth, pets_and_photos, health_records).
-- After this, do the in-app steps in S1-27_manual_test_checklist.md.

drop schema if exists pawsage_test cascade;
create schema pawsage_test;
grant usage on schema pawsage_test to anon, authenticated;

create type pawsage_test.result as (test text, expected text, got text, result text);

create function pawsage_test.become(uid uuid) returns void language plpgsql as $$
begin
  execute 'reset role';
  perform set_config('request.jwt.claim.sub', coalesce(uid::text, ''), true);
  perform set_config('request.jwt.claims',
    case when uid is null then ''
         else json_build_object('sub', uid, 'role', 'authenticated')::text end, true);
  if uid is not null then execute 'set local role authenticated'; end if;
end $$;

create function pawsage_test.try(sql text) returns text language plpgsql as $$
begin execute sql; return 'ok'; exception when others then return sqlstate; end $$;

-- Run a select that returns one text value.
create function pawsage_test.value_of(sql text) returns text language plpgsql as $$
declare v text;
begin execute sql into v; return coalesce(v, '(nothing)');
exception when others then return sqlstate;
end $$;

create function pawsage_test.mk(test text, expected text, got text)
returns pawsage_test.result language sql as $$
  select row(test, expected, got,
             case when expected = got then 'PASS' else 'FAIL' end)::pawsage_test.result
$$;

create function pawsage_test.run() returns setof pawsage_test.result language plpgsql as $$
declare
  a uuid := gen_random_uuid();     -- the owner
  b uuid := gen_random_uuid();     -- a second owner
  pet uuid := gen_random_uuid();
  detail_id uuid := gen_random_uuid();
  -- This is exactly how the app sorts: newest date first, then newest saved first.
  timeline_sql text;
  expected_order text := 'Follow-up visit > Rabies dose > Antibiotic course > First checkup > Old vaccination';
  first_read text;
  res pawsage_test.result[] := '{}';
begin
  begin
    perform pawsage_test.become(null);
    insert into auth.users (id, email, raw_user_meta_data) values
      (a, 'test-a-' || a::text || '@pawsage.test', '{"full_name":"Test Owner","phone":"1"}'),
      (b, 'test-b-' || b::text || '@pawsage.test', '{"full_name":"Second Owner","phone":"2"}');
    insert into public.pets (id, owner_id, name, species) values (pet, a, 'History Pet', 'dog');

    timeline_sql := format($q$
      select string_agg(title, ' > ')
      from (select title from public.health_records
            where pet_id = %L
            order by record_date desc, created_at desc) s$q$, pet);

    ---------------------------------------------------------------
    -- The owner saves 5 entries, in a mixed-up order, as the app does
    ---------------------------------------------------------------
    perform pawsage_test.become(a);
    res := res
      || pawsage_test.mk('Save dose (10 Dec)', 'ok', pawsage_test.try(format($q$
           insert into public.health_records (pet_id, record_type, record_date, title, details, source, created_by, created_at)
           values (%L, 'dose', date '2026-12-10', 'Rabies dose', '1 ml, left leg', 'owner', %L, timestamptz '2026-12-10 09:00+00')$q$, pet, a)))
      || pawsage_test.mk('Save visit (1 Nov)', 'ok', pawsage_test.try(format($q$
           insert into public.health_records (pet_id, record_type, record_date, title, details, source, created_by, created_at)
           values (%L, 'visit', date '2026-11-01', 'First checkup', 'Weight and teeth checked', 'owner', %L, timestamptz '2026-11-01 10:00+00')$q$, pet, a)))
      || pawsage_test.mk('Save treatment (20 Nov)', 'ok', pawsage_test.try(format($q$
           insert into public.health_records (id, pet_id, record_type, record_date, title, details, source, created_by, created_at)
           values (%L, %L, 'treatment', date '2026-11-20', 'Antibiotic course', 'Amoxicillin twice a day for 5 days', 'owner', %L, timestamptz '2026-11-20 11:00+00')$q$, detail_id, pet, a)))
      || pawsage_test.mk('Save visit (10 Dec, saved later same day)', 'ok', pawsage_test.try(format($q$
           insert into public.health_records (pet_id, record_type, record_date, title, details, source, created_by, created_at)
           values (%L, 'visit', date '2026-12-10', 'Follow-up visit', 'Looks healthy', 'owner', %L, timestamptz '2026-12-10 15:00+00')$q$, pet, a)))
      || pawsage_test.mk('Save dose (5 Jan, old entry)', 'ok', pawsage_test.try(format($q$
           insert into public.health_records (pet_id, record_type, record_date, title, details, source, created_by, created_at)
           values (%L, 'dose', date '2026-01-05', 'Old vaccination', '', 'owner', %L, timestamptz '2026-12-11 08:00+00')$q$, pet, a)));

    ---------------------------------------------------------------
    -- Timeline: order, source, count, types
    ---------------------------------------------------------------
    first_read := pawsage_test.value_of(timeline_sql);
    res := res
      || pawsage_test.mk('Timeline order: newest date first, later-saved first on same date',
           expected_order, first_read)
      || pawsage_test.mk('Number of entries', '5',
           pawsage_test.value_of(format('select count(*)::text from public.health_records where pet_id = %L', pet)))
      || pawsage_test.mk('Every entry shows source: owner', 'owner',
           pawsage_test.value_of(format('select string_agg(distinct source, '','') from public.health_records where pet_id = %L', pet)))
      || pawsage_test.mk('Visits, treatments and doses are all kept', 'dose,treatment,visit',
           pawsage_test.value_of(format('select string_agg(distinct record_type, '','' order by record_type) from public.health_records where pet_id = %L', pet)));

    ---------------------------------------------------------------
    -- Open one entry: date, source and full details
    ---------------------------------------------------------------
    res := res || pawsage_test.mk('Open an entry: date, source and full details',
           '2026-11-20 | owner | Amoxicillin twice a day for 5 days',
           pawsage_test.value_of(format('select record_date::text || '' | '' || source || '' | '' || details from public.health_records where id = %L', detail_id)));

    ---------------------------------------------------------------
    -- Reopen the app: a brand new session must give the same order
    ---------------------------------------------------------------
    perform pawsage_test.become(null);
    perform pawsage_test.become(a);
    res := res || pawsage_test.mk('After reopening: same order', first_read, pawsage_test.value_of(timeline_sql));

    ---------------------------------------------------------------
    -- Source cannot be faked, and others cannot see the history
    ---------------------------------------------------------------
    res := res || pawsage_test.mk('Owner cannot save an entry with source vet', '42501',
           pawsage_test.try(format($q$
             insert into public.health_records (pet_id, record_type, record_date, title, source, created_by)
             values (%L, 'visit', date '2026-12-12', 'Fake vet entry', 'vet', %L)$q$, pet, a)));

    perform pawsage_test.become(b);
    res := res || pawsage_test.mk('Second owner sees an empty timeline', '(nothing)', pawsage_test.value_of(timeline_sql));

    perform pawsage_test.become(null);
    raise exception 'rollback' using errcode = 'PW001';
  exception when sqlstate 'PW001' then
    null;
  end;

  return query select * from unnest(res);
end $$;

select * from pawsage_test.run();

-- Optional cleanup after you have read the result:
-- drop schema pawsage_test cascade;
