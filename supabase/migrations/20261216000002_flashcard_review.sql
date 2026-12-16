-- Phase 4: flashcard review writes. SM-2 is computed in Dart (lib/features/flashcard/domain/sm2.dart);
-- these functions only store the result, so a dropped connection never leaves a card moved without its log.
-- All run as the caller (security invoker): RLS still applies, auth.uid() is checked explicitly.

-- One review: update the card, log it, add it to today's stats (study day in the user's timezone). One transaction.
create function public.record_review(
  p_card_id       uuid,
  p_rating        int,
  p_ease_factor   double precision,
  p_interval_days int,
  p_repetitions   int,
  p_due_at        timestamptz,
  p_duration_ms   int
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
  insert into public.daily_stats (user_id, stat_date, cards_reviewed, study_ms)
  values (uid, (now() at time zone coalesce(tz, 'Asia/Ho_Chi_Minh'))::date, 1, duration)
  on conflict (user_id, stat_date) do update
  set cards_reviewed = public.daily_stats.cards_reviewed + 1,
      study_ms = public.daily_stats.study_ms + excluded.study_ms;
end;
$$;

-- "Học bộ này": add a card for every word of the deck the user does not have yet. Returns how many were added.
create function public.start_deck(p_deck_id uuid)
returns int
language plpgsql
set search_path = ''
as $$
declare
  added int;
begin
  if auth.uid() is null then
    raise exception 'not signed in' using errcode = '28000';
  end if;

  -- RLS on words limits this to decks the user can see.
  insert into public.user_cards (user_id, word_id)
  select auth.uid(), w.id from public.words w where w.deck_id = p_deck_id
  on conflict (user_id, word_id) do nothing;
  get diagnostics added = row_count;
  return added;
end;
$$;

revoke execute on function public.record_review(uuid, int, double precision, int, int, timestamptz, int) from public, anon;
revoke execute on function public.start_deck(uuid) from public, anon;
grant execute on function public.record_review(uuid, int, double precision, int, int, timestamptz, int) to authenticated;
grant execute on function public.start_deck(uuid) to authenticated;

-- A learner's own word (self-made now; tapped in a reading or looked up later) goes straight into their reviews.
create function public.enroll_own_word()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  insert into public.user_cards (user_id, word_id)
  values (new.owner_id, new.id)
  on conflict (user_id, word_id) do nothing;
  return new;
end;
$$;

create trigger words_enroll_owner
  after insert on public.words
  for each row when (new.owner_id is not null)
  execute function public.enroll_own_word();
