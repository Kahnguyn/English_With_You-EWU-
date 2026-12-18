-- Checks for Phase 8.4 (XP in record_review / record_exercise_attempt, badges RLS, no duplicate badge).
-- Needs the two demo accounts. Everything runs in one transaction and is rolled back.
-- Run: npx supabase db query --remote -f supabase/tests/xp_badges_check.sql  → result "ALL CHECKS PASSED"
begin;
select set_config('request.jwt.claims', json_build_object('sub', (select id from auth.users where email = 'learner@example.com'), 'role', 'authenticated')::text, true);
set local role authenticated;
do $$
declare
  today date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
  c uuid; ex uuid; b uuid; xp_before int; xp_after int; n int;
begin
  if auth.uid() is null then raise exception 'learner@example.com missing'; end if;
  if (select count(*) from public.badges) < 6 then raise exception 'badges not seeded'; end if;

  perform public.start_deck('11111111-0000-0000-0000-000000000002');
  select uc.id into c from public.user_cards uc join public.words w on w.id = uc.word_id
  where w.deck_id = '11111111-0000-0000-0000-000000000002' limit 1;
  select coalesce(sum(xp), 0) into xp_before from public.daily_stats where stat_date = today;

  -- Review: +10 XP.
  perform public.record_review(c, 4, 2.5, 1, 1, now() + interval '1 day', 1000, 10);
  select xp into xp_after from public.daily_stats where stat_date = today;
  if xp_after <> xp_before + 10 then raise exception 'review XP % -> %', xp_before, xp_after; end if;

  -- Correct answer: +20 XP; huge value capped at 100.
  select id into ex from public.grammar_exercises limit 1;
  perform public.record_exercise_attempt(ex, 'x', true, 1000, 20);
  perform public.record_exercise_attempt(ex, 'x', true, 1000, 999999);
  select xp into xp_after from public.daily_stats where stat_date = today;
  if xp_after <> xp_before + 10 + 20 + 100 then raise exception 'exercise XP or cap wrong: %', xp_after - xp_before; end if;

  -- Old call without p_xp still works (0 XP).
  perform public.record_exercise_attempt(ex, 'x', false, 1000);
  if (select xp from public.daily_stats where stat_date = today) <> xp_after then raise exception 'default XP not 0'; end if;

  -- Badge once only: the primary key rejects a second row.
  select id into b from public.badges where code = 'first_review';
  insert into public.user_badges (user_id, badge_id) values (auth.uid(), b) on conflict do nothing;
  insert into public.user_badges (user_id, badge_id) values (auth.uid(), b) on conflict do nothing;
  if (select count(*) from public.user_badges where badge_id = b) <> 1 then raise exception 'badge earned twice'; end if;

  -- Learner cannot give a badge to someone else, nor edit the catalogue.
  begin
    insert into public.user_badges (user_id, badge_id)
    values ((select id from auth.users where email = 'admin@example.com'), b);
    raise exception 'badge given to another user';
  exception when insufficient_privilege then null;
  end;
  update public.badges set name = 'hacked' where id = b;
  get diagnostics n = row_count;
  if n <> 0 then raise exception 'learner edited a badge'; end if;
end $$;
select 'ALL CHECKS PASSED' as result;
rollback;
