-- Per-user learning progress. Every row belongs to exactly one user; nobody else can read it.
-- All moments are timestamptz (UTC); only stat_date is a "study day" in the user's timezone.

create table public.user_cards (
  id               uuid primary key default gen_random_uuid(),
  user_id          uuid not null references public.profiles (id) on delete cascade,
  word_id          uuid not null references public.words (id) on delete cascade,
  -- SM-2 state
  ease_factor      double precision not null default 2.5 check (ease_factor >= 1.3),
  interval_days    int not null default 0 check (interval_days >= 0),
  repetitions      int not null default 0 check (repetitions >= 0),
  due_at           timestamptz not null default now(),
  last_reviewed_at timestamptz,
  created_at       timestamptz not null default now(),
  unique (user_id, word_id)
);

create index user_cards_user_due_idx on public.user_cards (user_id, due_at);

create table public.review_logs (
  id                   bigint generated always as identity primary key,
  user_id              uuid not null references public.profiles (id) on delete cascade,
  card_id              uuid not null references public.user_cards (id) on delete cascade,
  rating               smallint not null check (rating between 0 and 5), -- SM-2 quality
  interval_before_days int not null,
  interval_after_days  int not null,
  duration_ms          int not null default 0 check (duration_ms >= 0),
  reviewed_at          timestamptz not null default now()
);

create index review_logs_user_reviewed_idx on public.review_logs (user_id, reviewed_at);
create index review_logs_card_id_idx on public.review_logs (card_id);

create table public.exercise_attempts (
  id           bigint generated always as identity primary key,
  user_id      uuid not null references public.profiles (id) on delete cascade,
  exercise_id  uuid not null references public.grammar_exercises (id) on delete cascade,
  answer       text not null,
  is_correct   boolean not null,
  duration_ms  int not null default 0 check (duration_ms >= 0),
  attempted_at timestamptz not null default now()
);

create index exercise_attempts_user_attempted_idx on public.exercise_attempts (user_id, attempted_at);
create index exercise_attempts_exercise_id_idx on public.exercise_attempts (exercise_id);

create table public.daily_stats (
  user_id         uuid not null references public.profiles (id) on delete cascade,
  stat_date       date not null, -- study day in the user's timezone
  cards_reviewed  int not null default 0,
  exercises_done  int not null default 0,
  correct_answers int not null default 0,
  study_ms        bigint not null default 0,
  xp              int not null default 0,
  primary key (user_id, stat_date)
);

alter table public.user_cards enable row level security;
alter table public.review_logs enable row level security;
alter table public.exercise_attempts enable row level security;
alter table public.daily_stats enable row level security;

create policy "user_cards: own rows" on public.user_cards for all to authenticated
  using (user_id = auth.uid())
  -- the word must be one the user can see (FK checks ignore RLS)
  with check (user_id = auth.uid() and exists (select 1 from public.words w where w.id = word_id));

create policy "review_logs: own rows" on public.review_logs for all to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid() and exists (select 1 from public.user_cards c where c.id = card_id));

create policy "exercise_attempts: own rows" on public.exercise_attempts for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

create policy "daily_stats: own rows" on public.daily_stats for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
