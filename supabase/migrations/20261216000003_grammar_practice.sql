-- Phase 6: grammar practice. Answers are graded in Dart (lib/features/grammar/domain/grading.dart);
-- this function only stores the result, like record_review in Phase 4. Runs as the caller: RLS still applies.

-- One answered exercise: log the attempt and add it to today's stats (study day in the user's timezone). One transaction.
create function public.record_exercise_attempt(
  p_exercise_id uuid,
  p_answer      text,
  p_is_correct  boolean,
  p_duration_ms int
)
returns void
language plpgsql
set search_path = ''
as $$
declare
  uid      uuid := auth.uid();
  tz       text;
  duration int := least(greatest(coalesce(p_duration_ms, 0), 0), 120000); -- same 120 s cap as the app
begin
  if uid is null then
    raise exception 'not signed in' using errcode = '28000';
  end if;

  -- The foreign key rejects an unknown exercise.
  insert into public.exercise_attempts (user_id, exercise_id, answer, is_correct, duration_ms)
  values (uid, p_exercise_id, left(coalesce(p_answer, ''), 500), coalesce(p_is_correct, false), duration);

  select timezone into tz from public.profiles where id = uid;
  insert into public.daily_stats (user_id, stat_date, exercises_done, correct_answers, study_ms)
  values (uid, (now() at time zone coalesce(tz, 'Asia/Ho_Chi_Minh'))::date, 1, coalesce(p_is_correct, false)::int, duration)
  on conflict (user_id, stat_date) do update
  set exercises_done = public.daily_stats.exercises_done + 1,
      correct_answers = public.daily_stats.correct_answers + excluded.correct_answers,
      study_ms = public.daily_stats.study_ms + excluded.study_ms;
end;
$$;

revoke execute on function public.record_exercise_attempt(uuid, text, boolean, int) from public, anon;
grant execute on function public.record_exercise_attempt(uuid, text, boolean, int) to authenticated;

-- Content fix for databases already seeded (seed.sql carries the same text for fresh ones; on a fresh
-- database these updates touch 0 rows because migrations run before the seed).
-- 1) Reorder exercises: other word orders that are also correct English.
update public.grammar_exercises e
set payload = jsonb_set(e.payload, '{accepted}', (e.payload -> 'accepted') || fix.extra)
from (values
  ('22222222-0000-0000-0000-000000000001'::uuid, 4, '["Every morning I drink coffee"]'::jsonb),
  ('22222222-0000-0000-0000-000000000001'::uuid, 7, '["On Sundays he does not work"]'::jsonb),
  ('22222222-0000-0000-0000-000000000002'::uuid, 4, '["Yesterday she didn''t eat breakfast"]'::jsonb),
  ('22222222-0000-0000-0000-000000000003'::uuid, 4, '["Today the weather is hotter than yesterday"]'::jsonb),
  ('22222222-0000-0000-0000-000000000003'::uuid, 8, '["That phone is more expensive than this one", "That one is more expensive than this phone"]'::jsonb)
) as fix(lesson_id, sort_order, extra)
where e.lesson_id = fix.lesson_id and e.sort_order = fix.sort_order and e.type = 'reorder';

-- 2) Lessons: reference sources at the end of the theory.
update public.grammar_lessons l
set content = l.content || E'\n\n## Nguồn tham khảo\n' || fix.sources
from (values
  ('22222222-0000-0000-0000-000000000001'::uuid,
   E'- British Council LearnEnglish – Grammar: Present simple\n- Cambridge Dictionary – Grammar: Present simple (I work)'),
  ('22222222-0000-0000-0000-000000000002'::uuid,
   E'- British Council LearnEnglish – Grammar: Past simple\n- Cambridge Dictionary – Grammar: Past simple (I worked)'),
  ('22222222-0000-0000-0000-000000000003'::uuid,
   E'- British Council LearnEnglish – Grammar: Comparative and superlative adjectives\n- Cambridge Dictionary – Grammar: Comparison: adjectives (bigger, biggest, more interesting)')
) as fix(id, sources)
where l.id = fix.id and l.content not like '%## Nguồn tham khảo%';
