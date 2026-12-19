-- Phase 8.4: XP and badges. XP amounts and badge rules are decided in Dart
-- (lib/features/gamification/domain/gamification.dart); the database only stores them.

-- 1) Badges: the catalogue (shared, admins edit) and the ones each learner earned.
-- rule examples: {"type": "reviews", "min": 1}, {"type": "streak", "min": 7},
--                {"type": "mastered", "min": 50}, {"type": "lessons_completed", "min": 3}
create table public.badges (
  id          uuid primary key default gen_random_uuid(),
  code        text not null unique,
  name        text not null,
  description text not null,
  icon        text not null, -- icon name the app maps to a Material icon
  rule        jsonb not null check (jsonb_typeof(rule -> 'min') = 'number'),
  sort_order  int not null default 0,
  created_at  timestamptz not null default now()
);

create table public.user_badges (
  user_id   uuid not null references public.profiles (id) on delete cascade,
  badge_id  uuid not null references public.badges (id) on delete cascade,
  earned_at timestamptz not null default now(),
  primary key (user_id, badge_id) -- a badge can be earned only once
);

alter table public.badges enable row level security;
alter table public.user_badges enable row level security;

create policy "badges: read" on public.badges for select to authenticated using (true);
create policy "badges: admin write" on public.badges for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- Learners read and add their own badges; nobody edits or removes one from the app.
create policy "user_badges: read own" on public.user_badges for select to authenticated
  using (user_id = auth.uid());
create policy "user_badges: add own" on public.user_badges for insert to authenticated
  with check (user_id = auth.uid());

grant select, insert, update, delete on public.badges to authenticated;
grant select, insert on public.user_badges to authenticated;

insert into public.badges (code, name, description, icon, rule, sort_order) values
  ('first_review', 'Bước đầu tiên', 'Ôn thẻ lần đầu tiên', 'flag', '{"type": "reviews", "min": 1}', 1),
  ('streak_3', 'Lửa nhỏ', 'Học 3 ngày liên tiếp', 'fire', '{"type": "streak", "min": 3}', 2),
  ('streak_7', 'Lửa bền bỉ', 'Học 7 ngày liên tiếp', 'flame', '{"type": "streak", "min": 7}', 3),
  ('mastered_50', 'Kho từ 50', 'Thuộc 50 từ', 'star', '{"type": "mastered", "min": 50}', 4),
  ('mastered_100', 'Kho từ 100', 'Thuộc 100 từ', 'trophy', '{"type": "mastered", "min": 100}', 5),
  ('grammar_3', 'Nắm chắc ngữ pháp', 'Hoàn thành 3 bài ngữ pháp', 'book', '{"type": "lessons_completed", "min": 3}', 6)
on conflict (code) do nothing;

-- 2) XP goes into daily_stats.xp inside the same transaction as the review / attempt.
-- The old functions are dropped and recreated with one more argument, p_xp, which has a default so a client
-- that does not send it still works (it just earns 0 XP). The cap stops a tampered client from adding huge
-- numbers in one call; XP is still computed in the app (accepted limitation, see the Phase 8.4 report).
drop function public.record_review(uuid, int, double precision, int, int, timestamptz, int);
drop function public.record_exercise_attempt(uuid, text, boolean, int);

create function public.record_review(
  p_card_id       uuid,
  p_rating        int,
  p_ease_factor   double precision,
  p_interval_days int,
  p_repetitions   int,
  p_due_at        timestamptz,
  p_duration_ms   int,
  p_xp            int default 0
)
returns void
language plpgsql
set search_path = ''
as $$
declare
  uid      uuid := auth.uid();
  v_before int;
  tz       text;
  duration int := least(greatest(coalesce(p_duration_ms, 0), 0), 60000); -- same 60 s cap as the app
  xp       int := least(greatest(coalesce(p_xp, 0), 0), 100);
begin
  if uid is null then
    raise exception 'not signed in' using errcode = '28000';
  end if;

  select interval_days into v_before
  from public.user_cards
  where id = p_card_id and user_id = uid
  for update;
  if not found then
    raise exception 'card not found' using errcode = 'P0002';
  end if;

  -- Column checks reject ease < 1.3, negative interval/repetitions and rating outside 0..5.
  update public.user_cards
  set ease_factor = p_ease_factor,
      interval_days = p_interval_days,
      repetitions = p_repetitions,
      due_at = p_due_at,
      last_reviewed_at = now()
  where id = p_card_id;

  insert into public.review_logs (user_id, card_id, rating, interval_before_days, interval_after_days, duration_ms)
  values (uid, p_card_id, p_rating, v_before, p_interval_days, duration);

  select timezone into tz from public.profiles where id = uid;
  insert into public.daily_stats (user_id, stat_date, cards_reviewed, study_ms, xp)
  values (uid, (now() at time zone coalesce(tz, 'Asia/Ho_Chi_Minh'))::date, 1, duration, xp)
  on conflict (user_id, stat_date) do update
  set cards_reviewed = public.daily_stats.cards_reviewed + 1,
      study_ms = public.daily_stats.study_ms + excluded.study_ms,
      xp = public.daily_stats.xp + excluded.xp;
end;
$$;

create function public.record_exercise_attempt(
  p_exercise_id uuid,
  p_answer      text,
  p_is_correct  boolean,
  p_duration_ms int,
  p_xp          int default 0
)
returns void
language plpgsql
set search_path = ''
as $$
declare
  uid      uuid := auth.uid();
  tz       text;
  duration int := least(greatest(coalesce(p_duration_ms, 0), 0), 120000); -- same 120 s cap as the app
  xp       int := least(greatest(coalesce(p_xp, 0), 0), 100);
begin
  if uid is null then
    raise exception 'not signed in' using errcode = '28000';
  end if;

  -- The foreign key rejects an unknown exercise.
  insert into public.exercise_attempts (user_id, exercise_id, answer, is_correct, duration_ms)
  values (uid, p_exercise_id, left(coalesce(p_answer, ''), 500), coalesce(p_is_correct, false), duration);

  select timezone into tz from public.profiles where id = uid;
  insert into public.daily_stats (user_id, stat_date, exercises_done, correct_answers, study_ms, xp)
  values (uid, (now() at time zone coalesce(tz, 'Asia/Ho_Chi_Minh'))::date, 1, coalesce(p_is_correct, false)::int, duration, xp)
  on conflict (user_id, stat_date) do update
  set exercises_done = public.daily_stats.exercises_done + 1,
      correct_answers = public.daily_stats.correct_answers + excluded.correct_answers,
      study_ms = public.daily_stats.study_ms + excluded.study_ms,
      xp = public.daily_stats.xp + excluded.xp;
end;
$$;

revoke execute on function public.record_review(uuid, int, double precision, int, int, timestamptz, int, int) from public, anon;
revoke execute on function public.record_exercise_attempt(uuid, text, boolean, int, int) from public, anon;
grant execute on function public.record_review(uuid, int, double precision, int, int, timestamptz, int, int) to authenticated;
grant execute on function public.record_exercise_attempt(uuid, text, boolean, int, int) to authenticated;

-- 3) XP for history saved before this migration, with the same amounts as the app (10 per review, 20 per correct answer).
update public.daily_stats
set xp = cards_reviewed * 10 + correct_answers * 20
where xp = 0 and (cards_reviewed > 0 or correct_answers > 0);
