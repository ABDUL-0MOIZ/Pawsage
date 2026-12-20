-- S1-25: Test owner privacy (AA-02, PC-01, HR-02).
-- Checks that a second owner (and admin, vet, logged-out user) cannot open
-- another owner's pet, health records or photos.
--
-- HOW TO RUN: paste this whole file in the Supabase SQL Editor and press Run.
-- You will see a table. Every row must say PASS.
-- Nothing is saved: the fake users and data are rolled back automatically.
-- Run it AFTER the three migrations (auth, pets_and_photos, health_records).

drop schema if exists pawsage_test cascade;
create schema pawsage_test;
grant usage on schema pawsage_test to anon, authenticated;

create type pawsage_test.result as (test text, expected text, got text, result text);

-- Act as a logged-in user (pass the user id), or as the admin (pass null).
create function pawsage_test.become(uid uuid) returns void language plpgsql as $$
begin
  execute 'reset role';
  perform set_config('request.jwt.claim.sub', coalesce(uid::text, ''), true);
  perform set_config('request.jwt.claims',
    case when uid is null then ''
         else json_build_object('sub', uid, 'role', 'authenticated')::text end, true);
  if uid is not null then execute 'set local role authenticated'; end if;
end $$;

-- Act as a logged-out visitor.
create function pawsage_test.become_anon() returns void language plpgsql as $$
begin
  execute 'reset role';
  perform set_config('request.jwt.claim.sub', '', true);
  perform set_config('request.jwt.claims', '', true);
  execute 'set local role anon';
end $$;

-- Run a statement. Returns 'ok', or the error code if it was blocked (42501 = not allowed).
create function pawsage_test.try(sql text) returns text language plpgsql as $$
begin execute sql; return 'ok'; exception when others then return sqlstate; end $$;

-- How many rows a select can see.
create function pawsage_test.count_of(sql text) returns text language plpgsql as $$
declare n bigint;
begin
  execute 'select count(*) from (' || sql || ') s' into n;
  return n::text;
exception when others then return sqlstate;
end $$;

-- How many rows an update or delete changed.
create function pawsage_test.changed(sql text) returns text language plpgsql as $$
declare n bigint;
begin
  execute sql; get diagnostics n = row_count; return n::text;
exception when others then return sqlstate;
end $$;

create function pawsage_test.mk(test text, expected text, got text)
returns pawsage_test.result language sql as $$
  select row(test, expected, got,
             case when expected = got then 'PASS' else 'FAIL' end)::pawsage_test.result
$$;

create function pawsage_test.run() returns setof pawsage_test.result language plpgsql as $$
declare
  a uuid := gen_random_uuid();     -- owner A (owns everything)
  b uuid := gen_random_uuid();     -- owner B (the second owner)
  v uuid := gen_random_uuid();     -- vet
  z uuid := gen_random_uuid();     -- admin
  pet uuid := gen_random_uuid();   -- A's pet
  rec uuid := gen_random_uuid();   -- A's record
  petb uuid := gen_random_uuid();  -- B's own pet
  photo text;
  r record;
  got text;
  res pawsage_test.result[] := '{}';
begin
  begin
    ---------------------------------------------------------------
    -- Setup (as database admin): 4 users, then 1 pet, 1 record, 1 photo for A
    ---------------------------------------------------------------
    perform pawsage_test.become(null);
    insert into auth.users (id, email, raw_user_meta_data) values
      (a, 'test-a-' || a::text || '@pawsage.test', '{"full_name":"Test Owner A","phone":"1"}'),
      (b, 'test-b-' || b::text || '@pawsage.test', '{"full_name":"Test Owner B","phone":"2"}'),
      (v, 'test-v-' || v::text || '@pawsage.test', '{"full_name":"Test Vet","phone":"3","requested_role":"vet"}'),
      (z, 'test-z-' || z::text || '@pawsage.test', '{"full_name":"Test Admin","phone":"4"}');
    update public.profiles set role = 'admin' where id = z;

    photo := a::text || '/' || pet::text || '/photo.jpg';
    insert into public.pets (id, owner_id, name, species, photo_path)
      values (pet, a, 'Test Pet', 'dog', photo);
    insert into public.health_records (id, pet_id, record_type, record_date, title, details, source, created_by)
      values (rec, pet, 'visit', date '2026-12-01', 'Private visit', 'Private details', 'owner', a);
    insert into storage.objects (bucket_id, name) values ('pet-photos', photo);

    ---------------------------------------------------------------
    -- Owner A: can use own data, cannot fake the source
    ---------------------------------------------------------------
    perform pawsage_test.become(a);
    res := res
      || pawsage_test.mk('A can read their own pet', '1',
           pawsage_test.count_of(format('select 1 from public.pets where id = %L', pet)))
      || pawsage_test.mk('A can read their own record', '1',
           pawsage_test.count_of(format('select 1 from public.health_records where id = %L', rec)))
      || pawsage_test.mk('A can see their own photo', '1',
           pawsage_test.count_of(format('select 1 from storage.objects where bucket_id = ''pet-photos'' and name = %L', photo)))
      || pawsage_test.mk('A can add a record (source owner) to own pet', 'ok',
           pawsage_test.try(format($q$insert into public.health_records (pet_id, record_type, record_date, title, source, created_by)
             values (%L, 'dose', date '2026-12-02', 'Own dose', 'owner', %L)$q$, pet, a)))
      || pawsage_test.mk('A cannot save a record with source vet', '42501',
           pawsage_test.try(format($q$insert into public.health_records (pet_id, record_type, record_date, title, source, created_by)
             values (%L, 'visit', date '2026-12-02', 'Fake vet record', 'vet', %L)$q$, pet, a)))
      || pawsage_test.mk('A cannot save a record in another user''s name', '42501',
           pawsage_test.try(format($q$insert into public.health_records (pet_id, record_type, record_date, title, source, created_by)
             values (%L, 'visit', date '2026-12-02', 'Wrong author', 'owner', %L)$q$, pet, b)))
      || pawsage_test.mk('A cannot edit a saved record (history is fixed)', '42501',
           pawsage_test.try(format('update public.health_records set title = ''Changed'' where id = %L', rec)))
      || pawsage_test.mk('A cannot delete a saved record', '42501',
           pawsage_test.try(format('delete from public.health_records where id = %L', rec)));

    ---------------------------------------------------------------
    -- Owner B (second owner): must not reach any of A's private data
    ---------------------------------------------------------------
    perform pawsage_test.become(b);
    res := res
      || pawsage_test.mk('B cannot read A''s pet', '0',
           pawsage_test.count_of(format('select 1 from public.pets where id = %L', pet)))
      || pawsage_test.mk('B cannot read A''s records', '0',
           pawsage_test.count_of(format('select 1 from public.health_records where pet_id = %L', pet)))
      || pawsage_test.mk('B cannot see A''s photo', '0',
           pawsage_test.count_of(format('select 1 from storage.objects where bucket_id = ''pet-photos'' and name = %L', photo)))
      || pawsage_test.mk('B cannot add a record to A''s pet', '42501',
           pawsage_test.try(format($q$insert into public.health_records (pet_id, record_type, record_date, title, source, created_by)
             values (%L, 'visit', date '2026-12-02', 'B writes on A pet', 'owner', %L)$q$, pet, b)))
      || pawsage_test.mk('B cannot change A''s pet', '0',
           pawsage_test.changed(format('update public.pets set name = ''Hacked'' where id = %L', pet)))
      || pawsage_test.mk('B cannot delete A''s pet', '0',
           pawsage_test.changed(format('delete from public.pets where id = %L', pet)))
      || pawsage_test.mk('B cannot upload a photo into A''s pet folder', '42501',
           pawsage_test.try(format('insert into storage.objects (bucket_id, name) values (''pet-photos'', %L)',
             a::text || '/' || pet::text || '/b-upload.jpg')))
      || pawsage_test.mk('B cannot add a pet in A''s name', '42501',
           pawsage_test.try(format($q$insert into public.pets (owner_id, name, species) values (%L, 'Fake', 'cat')$q$, a)))
      || pawsage_test.mk('B can add their own pet', 'ok',
           pawsage_test.try(format($q$insert into public.pets (id, owner_id, name, species) values (%L, %L, 'B Pet', 'cat')$q$, petb, b)))
      || pawsage_test.mk('B cannot point their pet at A''s photo', '23514',
           pawsage_test.try(format('update public.pets set photo_path = %L where id = %L', photo, petb)));

    ---------------------------------------------------------------
    -- Admin and vet: no access to private pet data either
    ---------------------------------------------------------------
    for r in select * from (values ('Admin', z), ('Vet', v)) t(label, uid) loop
      perform pawsage_test.become(r.uid);
      res := res
        || pawsage_test.mk(r.label || ' cannot read A''s pet', '0',
             pawsage_test.count_of(format('select 1 from public.pets where id = %L', pet)))
        || pawsage_test.mk(r.label || ' cannot read A''s records', '0',
             pawsage_test.count_of(format('select 1 from public.health_records where pet_id = %L', pet)))
        || pawsage_test.mk(r.label || ' cannot see A''s photo', '0',
             pawsage_test.count_of(format('select 1 from storage.objects where bucket_id = ''pet-photos'' and name = %L', photo)));
    end loop;

    ---------------------------------------------------------------
    -- Logged-out visitor: nothing at all
    ---------------------------------------------------------------
    perform pawsage_test.become_anon();
    got := pawsage_test.count_of('select 1 from public.pets');
    res := res || pawsage_test.mk('Logged-out user cannot read pets', 'no access',
             case when got in ('0', '42501') then 'no access' else got end);
    got := pawsage_test.count_of('select 1 from public.health_records');
    res := res || pawsage_test.mk('Logged-out user cannot read records', 'no access',
             case when got in ('0', '42501') then 'no access' else got end);
    got := pawsage_test.count_of('select 1 from storage.objects where bucket_id = ''pet-photos''');
    res := res || pawsage_test.mk('Logged-out user cannot see photos', 'no access',
             case when got in ('0', '42501') then 'no access' else got end);

    -- Undo everything this test created.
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
