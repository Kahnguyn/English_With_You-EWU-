-- Checks for the Phase 8.2 table reading_passages and adding a word from a reading. Needs the two demo accounts
-- (run supabase/demo_progress.sql first so admin@example.com is an admin).
-- Everything runs in one transaction and is rolled back: nothing is left behind.
-- Run: npx supabase db query --remote -f supabase/tests/reading_check.sql  → result "ALL CHECKS PASSED"
begin;

-- Learner: reads every passage, cannot change them, a tapped word goes straight into reviews.
select set_config('request.jwt.claims', json_build_object('sub', (select id from auth.users where email = 'learner@example.com'), 'role', 'authenticated')::text, true);
set local role authenticated;
do $$
declare
  n int;
begin
  if auth.uid() is null then raise exception 'learner@example.com missing'; end if;

  select count(*) into n from public.reading_passages;
  if n < 4 then raise exception 'learner sees % passages, expected at least 4', n; end if;

  insert into public.reading_passages (title, content, source) values ('x', 'x', 'x');
  raise exception 'learner could insert a passage';
exception when insufficient_privilege then null; -- RLS with check failed: expected
end $$;

do $$
declare
  n int;
  w uuid;
begin
  update public.reading_passages set title = 'hacked';
  get diagnostics n = row_count;
  if n <> 0 then raise exception 'learner updated % passages', n; end if;
  delete from public.reading_passages;
  get diagnostics n = row_count;
  if n <> 0 then raise exception 'learner deleted % passages', n; end if;

  -- Same insert the app makes from WordSheet.
  insert into public.words (owner_id, term, meaning_vi, example_en, source)
  values (auth.uid(), 'zzreadingcheck', 'kiểm tra', 'This is a zzreadingcheck.', 'reading')
  returning id into w;
  if not exists (select 1 from public.user_cards where word_id = w and user_id = auth.uid()) then
    raise exception 'word from reading not enrolled in reviews';
  end if;

  -- The database also refuses a duplicate (any case).
  begin
    insert into public.words (owner_id, term, meaning_vi, source) values (auth.uid(), 'ZZReadingCheck', 'x', 'reading');
    raise exception 'duplicate own word accepted';
  exception when unique_violation then null;
  end;
end $$;
reset role;

-- Admin: can edit passages.
select set_config('request.jwt.claims', json_build_object('sub', (select id from auth.users where email = 'admin@example.com'), 'role', 'authenticated')::text, true);
set local role authenticated;
do $$
declare
  n int;
begin
  if not public.is_admin() then raise exception 'admin@example.com is not admin (run demo_progress.sql)'; end if;
  update public.reading_passages set title = title || ' (edited)' where id = '33333333-0000-0000-0000-000000000001';
  get diagnostics n = row_count;
  if n <> 1 then raise exception 'admin could not update a passage'; end if;
end $$;
reset role;

-- Signed out: nothing.
set local role anon;
do $$
begin
  begin
    perform 1 from public.reading_passages;
    raise exception 'anon could read passages';
  exception when insufficient_privilege then null;
  end;
end $$;
reset role;

select 'ALL CHECKS PASSED' as result;
rollback;
