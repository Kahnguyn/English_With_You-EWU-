-- Learning content. owner_id null = shared content managed by admins;
-- owner_id set = a learner's own cards (self-made, tapped in a reading, looked up in the dictionary).

create table public.decks (
  id          uuid primary key default gen_random_uuid(),
  owner_id    uuid references public.profiles (id) on delete cascade,
  title       text not null,
  description text,
  level       text,
  sort_order  int not null default 0,
  created_at  timestamptz not null default now()
);

create table public.words (
  id             uuid primary key default gen_random_uuid(),
  deck_id        uuid references public.decks (id) on delete cascade, -- null = learner card outside any deck
  owner_id       uuid references public.profiles (id) on delete cascade,
  term           text not null,
  part_of_speech text,
  phonetic       text,
  meaning_vi     text,
  definition_en  text,
  example_en     text,
  audio_url      text,
  source         text,
  created_at     timestamptz not null default now(),
  check (owner_id is not null or deck_id is not null) -- shared words always live in a deck
);

create index words_deck_id_idx on public.words (deck_id);
create index words_owner_id_idx on public.words (owner_id);
-- A learner cannot have the same word twice in their own cards.
create unique index words_owner_term_uniq on public.words (owner_id, lower(term)) where owner_id is not null;

create table public.grammar_lessons (
  id         uuid primary key default gen_random_uuid(),
  title      text not null,
  level      text,
  summary    text,
  content    text not null, -- short theory, markdown
  sort_order int not null default 0,
  created_at timestamptz not null default now()
);

-- payload by type:
--   fill_blank:      {"accepted": ["goes"], "explanation": "..."}
--   reorder:         {"tokens": ["She", "goes", "to", "school"], "accepted": ["She goes to school"], "explanation": "..."}
--   multiple_choice: {"options": ["a", "b", "c"], "accepted": ["b"], "explanation": "..."}
create table public.grammar_exercises (
  id         uuid primary key default gen_random_uuid(),
  lesson_id  uuid not null references public.grammar_lessons (id) on delete cascade,
  type       text not null check (type in ('fill_blank', 'reorder', 'multiple_choice')),
  prompt     text not null,
  payload    jsonb not null check (jsonb_typeof(payload -> 'accepted') = 'array'),
  sort_order int not null default 0,
  created_at timestamptz not null default now()
);

create index grammar_exercises_lesson_id_idx on public.grammar_exercises (lesson_id);

alter table public.decks enable row level security;
alter table public.words enable row level security;
alter table public.grammar_lessons enable row level security;
alter table public.grammar_exercises enable row level security;

-- decks & words: everyone reads shared content and their own; learners write only their own; admins write shared.
create policy "decks: read shared or own" on public.decks for select to authenticated
  using (owner_id is null or owner_id = auth.uid() or public.is_admin());
create policy "decks: write own or admin shared" on public.decks for all to authenticated
  using (owner_id = auth.uid() or (owner_id is null and public.is_admin()))
  with check (owner_id = auth.uid() or (owner_id is null and public.is_admin()));

create policy "words: read shared or own" on public.words for select to authenticated
  using (owner_id is null or owner_id = auth.uid() or public.is_admin());
create policy "words: write own or admin shared" on public.words for all to authenticated
  using (owner_id = auth.uid() or (owner_id is null and public.is_admin()))
  with check (
    (owner_id = auth.uid() and (deck_id is null or exists (
      select 1 from public.decks d where d.id = deck_id and d.owner_id = auth.uid())))
    or (owner_id is null and public.is_admin())
  );

create policy "grammar_lessons: read" on public.grammar_lessons for select to authenticated using (true);
create policy "grammar_lessons: admin write" on public.grammar_lessons for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

create policy "grammar_exercises: read" on public.grammar_exercises for select to authenticated using (true);
create policy "grammar_exercises: admin write" on public.grammar_exercises for all to authenticated
  using (public.is_admin()) with check (public.is_admin());
