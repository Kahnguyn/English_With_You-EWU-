-- Checks for Phase 8.5 (admin content screens): RLS lets only admins write shared content.
-- Needs the two demo accounts. Everything runs in one transaction and is rolled back.
-- Run: npx supabase db query --remote -f supabase/tests/admin_check.sql  → result "ALL CHECKS PASSED"
begin;

-- 1) As the learner: every write to shared content is refused or touches 0 rows.
select set_config('request.jwt.claims', json_build_object('sub', (select id from auth.users where email = 'learner@example.com'), 'role', 'authenticated')::text, true);
set local role authenticated;
do $$
declare
  deck uuid := '11111111-0000-0000-0000-000000000001';
  lesson uuid := '22222222-0000-0000-0000-000000000001';
  w uuid; n int;
begin
  if auth.uid() is null then raise exception 'learner@example.com missing'; end if;
  if public.is_admin() then raise exception 'learner is admin'; end if;
  select id into w from public.words where deck_id = deck limit 1;

  -- UPDATE/DELETE: RLS hides the rows, so 0 rows change (no error).
  update public.words set meaning_vi = 'hacked' where id = w;
  get diagnostics n = row_count; if n <> 0 then raise exception 'learner updated a shared word'; end if;
  delete from public.words where id = w;
  get diagnostics n = row_count; if n <> 0 then raise exception 'learner deleted a shared word'; end if;
  update public.decks set title = 'hacked' where id = deck;
  get diagnostics n = row_count; if n <> 0 then raise exception 'learner updated a shared deck'; end if;
  update public.grammar_lessons set title = 'hacked' where id = lesson;
  get diagnostics n = row_count; if n <> 0 then raise exception 'learner updated a lesson'; end if;
  delete from public.grammar_exercises where lesson_id = lesson;
  get diagnostics n = row_count; if n <> 0 then raise exception 'learner deleted exercises'; end if;
  update public.reading_passages set title = 'hacked';
  get diagnostics n = row_count; if n <> 0 then raise exception 'learner updated a reading passage'; end if;

  -- INSERT: refused with insufficient_privilege (42501).
  begin
    insert into public.words (deck_id, term, meaning_vi) values (deck, 'zz-hack', 'x');
    raise exception 'learner added a shared word';
  exception when insufficient_privilege then null;
  end;
  begin
    insert into public.decks (title) values ('zz-hack');
    raise exception 'learner added a shared deck';
  exception when insufficient_privilege then null;
  end;
  begin
    insert into public.grammar_lessons (title, content) values ('zz-hack', 'x');
    raise exception 'learner added a lesson';
  exception when insufficient_privilege then null;
  end;
  begin
    insert into public.reading_passages (title, content, source) values ('zz-hack', 'x', 'x');
    raise exception 'learner added a reading passage';
  exception when insufficient_privilege then null;
  end;
end $$;

-- 2) As the admin: the same writes work.
reset role;
select set_config('request.jwt.claims', json_build_object('sub', (select id from auth.users where email = 'admin@example.com'), 'role', 'authenticated')::text, true);
set local role authenticated;
do $$
declare
  deck uuid; w uuid; lesson uuid; n int;
begin
  if not public.is_admin() then raise exception 'admin@example.com is not admin (run demo_progress.sql)'; end if;
  insert into public.decks (title, sort_order) values ('zz-admin-deck', 99) returning id into deck;
  insert into public.words (deck_id, term, meaning_vi) values (deck, 'zz-admin-word', 'thử') returning id into w;
  update public.words set meaning_vi = 'đã sửa' where id = w;
  get diagnostics n = row_count; if n <> 1 then raise exception 'admin could not update a word'; end if;
  insert into public.grammar_lessons (title, content) values ('zz-admin-lesson', 'x') returning id into lesson;
  insert into public.grammar_exercises (lesson_id, type, prompt, payload)
  values (lesson, 'multiple_choice', 'q', '{"options": ["a", "b"], "accepted": ["b"], "explanation": ""}');
  delete from public.grammar_lessons where id = lesson;
  get diagnostics n = row_count; if n <> 1 then raise exception 'admin could not delete a lesson'; end if;
  insert into public.reading_passages (title, content, source) values ('zz-admin-reading', 'x', 'x');
  delete from public.reading_passages where title = 'zz-admin-reading';
  get diagnostics n = row_count; if n <> 1 then raise exception 'admin could not delete a reading passage'; end if;
  delete from public.decks where id = deck;
  get diagnostics n = row_count; if n <> 1 then raise exception 'admin could not delete a deck'; end if;
  if exists (select 1 from public.words where id = w) then raise exception 'deck delete did not cascade to words'; end if;
end $$;

select 'ALL CHECKS PASSED' as result;
rollback;
