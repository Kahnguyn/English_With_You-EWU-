-- Demo accounts: give admin its role and fill the learner with ~9 days of fake progress.
-- Run AFTER migrations + seed.sql and after creating the two accounts (see README "Tài khoản demo").
-- Safe to re-run: it wipes and rebuilds the learner's progress. All dates are relative to today,
-- so streak and the weekly chart still look right on the day of recording.
--
-- Result for the learner: streak 5 days (today not studied yet, so studying in the demo bumps it),
-- one day off 6 days ago, 6 mastered words, some cards due today, 6 new cards in "Daily Life".

do $$
declare
  learner uuid := (select id from auth.users where email = 'learner@example.com');
  admin   uuid := (select id from auth.users where email = 'admin@example.com');
  today   date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
begin
  if learner is null or admin is null then
    raise exception 'Create learner@example.com and admin@example.com in Authentication first';
  end if;

  update public.profiles set role = 'admin', display_name = 'Admin EWU' where id = admin;
  update public.profiles set role = 'learner', display_name = 'Người học Demo' where id = learner;

  delete from public.user_cards where user_id = learner; -- cascades to review_logs
  delete from public.exercise_attempts where user_id = learner;
  delete from public.daily_stats where user_id = learner;
  -- Badges are earned again after the first session of the demo, so the congratulation dialog shows on video.
  delete from public.user_badges where user_id = learner;

  -- "Daily Life" deck: words 1–6 mastered, 7–10 due today (or overdue), 11–14 due later, 15–20 new.
  insert into public.user_cards (user_id, word_id, ease_factor, interval_days, repetitions, due_at, last_reviewed_at)
  select learner, id,
    case when n <= 6 then 2.6 else 2.5 end,
    case when n <= 6 then 21 + n when n <= 14 then n - 6 else 0 end,
    case when n <= 6 then 4 when n <= 14 then 2 else 0 end,
    case when n <= 6 then now() + (n + 5) * interval '1 day'
         when n <= 14 then now() + (n - 10) * interval '1 day'
         else now() end,
    case when n <= 14 then now() - interval '1 day' end
  from (
    select id, row_number() over (order by term) as n
    from public.words where deck_id = '11111111-0000-0000-0000-000000000001'
  ) w;

  insert into public.review_logs (user_id, card_id, rating, interval_before_days, interval_after_days, duration_ms, reviewed_at)
  select learner, id, 4, greatest(interval_days - 2, 0), interval_days, 6000, now() - interval '1 day'
  from public.user_cards where user_id = learner and repetitions > 0;

  -- The learner's own cards ("Thẻ của tôi") lost their user_cards above: put them back as new cards.
  insert into public.user_cards (user_id, word_id)
  select learner, id from public.words where owner_id = learner
  on conflict (user_id, word_id) do nothing;

  -- Lesson 1 done 2 days ago, all correct.
  insert into public.exercise_attempts (user_id, exercise_id, answer, is_correct, duration_ms, attempted_at)
  select learner, id, payload -> 'accepted' ->> 0, true, 15000, now() - interval '2 days'
  from public.grammar_exercises where lesson_id = '22222222-0000-0000-0000-000000000001';

  -- Days 1..9 before today, skipping day 6.
  insert into public.daily_stats (user_id, stat_date, cards_reviewed, exercises_done, correct_answers, study_ms, xp)
  select learner, today - i,
    8 + (i * 3) % 9,
    case when i = 2 then 8 else 0 end,
    case when i = 2 then 8 else 0 end,
    (5 + (i * 7) % 11) * 60000,
    (8 + (i * 3) % 9) * 10 + case when i = 2 then 8 * 20 else 0 end -- 10 XP per review, 20 per correct answer
  from generate_series(1, 9) as i
  where i <> 6;
end;
$$;
