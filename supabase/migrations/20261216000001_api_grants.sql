-- Table privileges for the API roles. New Supabase projects no longer grant them by default, so without this
-- every app query failed with "permission denied" before RLS was even checked.
-- Grants open the table to the role; the RLS policies in the earlier migrations still decide which rows.
-- Every table added later (Phase 8) needs its own grant line like these.

-- Signed-out users get nothing; signed-in users never need TRUNCATE (it skips RLS) or TRIGGER/REFERENCES.
revoke all on all tables in schema public from anon;
revoke truncate, trigger, references on all tables in schema public from authenticated;

-- profiles: read via RLS; update stays limited to display_name, timezone, reminder_time (profiles migration).
grant select on public.profiles to authenticated;

grant select, insert, update, delete on
  public.decks,
  public.words,
  public.grammar_lessons,
  public.grammar_exercises,
  public.user_cards,
  public.review_logs,
  public.exercise_attempts,
  public.daily_stats
to authenticated;
