-- Checks for the Phase 4 functions (record_review, start_deck, own-word trigger). Needs the two demo accounts.
-- Everything runs in one transaction and is rolled back: nothing is left behind.
-- Run: npx supabase db query --remote -f supabase/tests/flashcard_check.sql  → result "ALL CHECKS PASSED"
begin;
select set_config('request.jwt.claims', json_build_object('sub', (select id from auth.users where email = 'learner@example.com'), 'role', 'authenticated')::text, true);
set local role authenticated;
do $$
declare
  deck uuid := '11111111-0000-0000-0000-000000000002';
  c uuid; n int; logs int; stats_before int; stats_after int; card_row public.user_cards;
begin
  if auth.uid() is null then raise exception 'learner@example.com missing'; end if;
  n := public.start_deck(deck);
  if n <> 20 and n <> 0 then raise exception 'start_deck added %', n; end if;
  if public.start_deck(deck) <> 0 then raise exception 'start_deck created duplicates'; end if;
  if (select count(*) from public.user_cards x join public.words w on w.id = x.word_id where w.deck_id = deck) <> 20 then raise exception 'wrong card count'; end if;

  select uc2.id into c from public.user_cards uc2 join public.words w on w.id = uc2.word_id where w.deck_id = deck limit 1;
  select count(*) into logs from public.review_logs;
  select coalesce(sum(cards_reviewed), 0) into stats_before from public.daily_stats where stat_date = (now() at time zone 'Asia/Ho_Chi_Minh')::date;
  perform public.record_review(c, 2, 2.18, 1, 0, now() + interval '1 day', 999999);
  select * into card_row from public.user_cards where id = c;
  if card_row.interval_days <> 1 or card_row.ease_factor <> 2.18 or card_row.last_reviewed_at is null then raise exception 'card not updated'; end if;
  if (select count(*) from public.review_logs) <> logs + 1 then raise exception 'log missing'; end if;
  if (select duration_ms from public.review_logs where card_id = c order by id desc limit 1) <> 60000 then raise exception 'duration not capped'; end if;
  select sum(cards_reviewed) into stats_after from public.daily_stats where stat_date = (now() at time zone 'Asia/Ho_Chi_Minh')::date;
  if stats_after <> stats_before + 1 then raise exception 'daily_stats not bumped % -> %', stats_before, stats_after; end if;

  begin
    perform public.record_review(c, 4, 1.0, 1, 1, now(), 1000);
    raise exception 'ease 1.0 accepted';
  exception when check_violation then null;
  end;

  insert into public.words (owner_id, term, meaning_vi) values (auth.uid(), 'zz-phase4-test', 'thử');
  if not exists (select 1 from public.user_cards uc3 join public.words w on w.id = uc3.word_id where w.term = 'zz-phase4-test') then
    raise exception 'own word not enrolled';
  end if;
  perform set_config('test.card', c::text, true);
end $$;
reset role;
update public.profiles set role = 'learner' where id = (select id from auth.users where email = 'admin@example.com'); -- second non-admin learner, rolled back

select set_config('request.jwt.claims', json_build_object('sub', (select id from auth.users where email = 'admin@example.com'), 'role', 'authenticated')::text, true);
set local role authenticated;
do $$
begin
  begin
    perform public.record_review(current_setting('test.card')::uuid, 5, 2.6, 3, 1, now(), 1000);
    raise exception 'other user changed the card';
  exception when sqlstate 'P0002' then null;
  end;
  if exists (select 1 from public.words where term = 'zz-phase4-test') then raise exception 'other user sees private word'; end if;
end $$;
reset role;

set local role anon;
do $$
begin
  begin
    perform public.start_deck('11111111-0000-0000-0000-000000000002');
    raise exception 'anon could call start_deck';
  exception when insufficient_privilege then null;
  end;
end $$;
reset role;
select 'ALL CHECKS PASSED' as result;
rollback;
