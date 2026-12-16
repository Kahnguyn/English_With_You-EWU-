-- Checks for the Phase 6 function record_exercise_attempt and the content fix. Needs the two demo accounts.
-- Everything runs in one transaction and is rolled back: nothing is left behind.
-- Run: npx supabase db query --remote -f supabase/tests/grammar_check.sql  → result "ALL CHECKS PASSED"
begin;
select set_config('request.jwt.claims', json_build_object('sub', (select id from auth.users where email = 'learner@example.com'), 'role', 'authenticated')::text, true);
set local role authenticated;
do $$
declare
  ex uuid;
  today date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
  attempts int; done_before int; correct_before int; ms_before bigint; s public.daily_stats;
begin
  if auth.uid() is null then raise exception 'learner@example.com missing'; end if;
  select id into ex from public.grammar_exercises
  where lesson_id = '22222222-0000-0000-0000-000000000001' and sort_order = 1;

  select count(*) into attempts from public.exercise_attempts;
  select coalesce(sum(exercises_done), 0), coalesce(sum(correct_answers), 0), coalesce(sum(study_ms), 0)
    into done_before, correct_before, ms_before from public.daily_stats where stat_date = today;

  perform public.record_exercise_attempt(ex, 'goes', true, 999999);
  perform public.record_exercise_attempt(ex, 'go', false, 5000);

  if (select count(*) from public.exercise_attempts) <> attempts + 2 then raise exception 'attempts missing'; end if;
  if (select duration_ms from public.exercise_attempts where exercise_id = ex and answer = 'goes' order by id desc limit 1) <> 120000 then
    raise exception 'duration not capped';
  end if;
  if (select is_correct from public.exercise_attempts where exercise_id = ex order by id desc limit 1) then
    raise exception 'wrong answer stored as correct';
  end if;
  select * into s from public.daily_stats where stat_date = today;
  if s.exercises_done <> done_before + 2 or s.correct_answers <> correct_before + 1 or s.study_ms <> ms_before + 125000 then
    raise exception 'daily_stats not bumped: done %, correct %, ms %', s.exercises_done, s.correct_answers, s.study_ms;
  end if;

  begin
    perform public.record_exercise_attempt(gen_random_uuid(), 'x', true, 1000);
    raise exception 'unknown exercise accepted';
  exception when foreign_key_violation then null;
  end;

  -- Content fix from the migration (or seed on a fresh database).
  if not exists (select 1 from public.grammar_exercises where payload -> 'accepted' ? 'Every morning I drink coffee') then
    raise exception 'reorder alternatives missing';
  end if;
  if exists (select 1 from public.grammar_lessons where content not like '%## Nguồn tham khảo%') then
    raise exception 'lesson without sources';
  end if;
end $$;
reset role;
update public.profiles set role = 'learner' where id = (select id from auth.users where email = 'admin@example.com'); -- second non-admin learner, rolled back

select set_config('request.jwt.claims', json_build_object('sub', (select id from auth.users where email = 'admin@example.com'), 'role', 'authenticated')::text, true);
set local role authenticated;
do $$
begin
  if exists (select 1 from public.exercise_attempts where user_id <> auth.uid()) then
    raise exception 'other user sees attempts';
  end if;
end $$;
reset role;

set local role anon;
do $$
begin
  begin
    perform public.record_exercise_attempt(gen_random_uuid(), 'x', true, 1000);
    raise exception 'anon could call record_exercise_attempt';
  exception when insufficient_privilege then null;
  end;
end $$;
reset role;
select 'ALL CHECKS PASSED' as result;
rollback;
