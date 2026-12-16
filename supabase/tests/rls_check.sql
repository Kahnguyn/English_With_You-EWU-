-- RLS check. Run in Supabase SQL Editor (or psql) as postgres, after migrations + seed.sql.
-- Safe on the shared project: it creates 3 throwaway users (learner A, learner B, admin) directly in auth.users
-- (no email is sent), runs every check as them, then deletes them; the cascade removes all their rows.
-- If anything fails unexpectedly the whole block rolls back, so the users are never left behind.
-- Result: one row per check, passed = true / false.

create temp table if not exists rls_results (n int, check_name text, passed boolean, detail text);
truncate rls_results;

do $$
declare
  a    uuid := gen_random_uuid(); -- learner A
  b    uuid := gen_random_uuid(); -- learner B
  adm  uuid := gen_random_uuid(); -- admin
  shared_word   uuid := (select id from public.words where owner_id is null order by term limit 1);
  shared_deck   uuid := (select id from public.decks where owner_id is null order by sort_order limit 1);
  shared_lesson uuid := (select id from public.grammar_lessons order by sort_order limit 1);
  names text[] := '{}';
  oks   boolean[] := '{}';
  notes text[] := '{}';
  cnt   int;
begin
  if shared_word is null or shared_lesson is null then
    raise exception 'Run seed.sql first: no shared words or grammar lessons found';
  end if;

  -- Setup as postgres. The on_auth_user_created trigger creates the 3 profiles.
  insert into auth.users (id, instance_id, aud, role, email, encrypted_password, raw_user_meta_data, raw_app_meta_data, created_at, updated_at, email_confirmed_at)
  select id, '00000000-0000-0000-0000-000000000000'::uuid, 'authenticated', 'authenticated',
         'rls-check-' || id || '@test.invalid', '', jsonb_build_object('display_name', name), '{}'::jsonb, now(), now(), now()
  from (values (a, 'RLS A'), (b, 'RLS B'), (adm, 'RLS Admin')) as u(id, name);
  update public.profiles set role = 'admin' where id = adm;
  insert into public.daily_stats (user_id, stat_date, cards_reviewed) values (a, current_date, 1), (b, current_date, 2);
  insert into public.user_cards (user_id, word_id) values (b, shared_word);

  -- ===== as learner A =====
  perform set_config('request.jwt.claims', json_build_object('sub', a, 'role', 'authenticated')::text, true);
  execute 'set local role authenticated';

  select count(*) into cnt from public.daily_stats where user_id = a;
  names := array_append(names, 'A đọc được tiến độ của chính mình'); oks := oks || (cnt = 1); notes := notes || format('rows=%s', cnt);

  select count(*) into cnt from public.daily_stats where user_id = b;
  names := array_append(names, 'A không đọc được daily_stats của B'); oks := oks || (cnt = 0); notes := notes || format('rows=%s', cnt);

  select count(*) into cnt from public.user_cards where user_id = b;
  names := array_append(names, 'A không đọc được user_cards của B'); oks := oks || (cnt = 0); notes := notes || format('rows=%s', cnt);

  select count(*) into cnt from public.profiles where id = b;
  names := array_append(names, 'A không đọc được hồ sơ của B'); oks := oks || (cnt = 0); notes := notes || format('rows=%s', cnt);

  begin
    insert into public.daily_stats (user_id, stat_date) values (b, current_date - 1);
    names := array_append(names, 'A không ghi được tiến độ cho B'); oks := oks || false; notes := array_append(notes, 'insert succeeded');
  exception when insufficient_privilege then
    names := array_append(names, 'A không ghi được tiến độ cho B'); oks := oks || true; notes := notes || sqlerrm;
  end;

  update public.words set term = term where id = shared_word;
  get diagnostics cnt = row_count;
  names := array_append(names, 'Người học không sửa được từ chung'); oks := oks || (cnt = 0); notes := notes || format('rows updated=%s', cnt);

  begin
    insert into public.words (deck_id, term) values (shared_deck, 'rls-check-shared');
    names := array_append(names, 'Người học không thêm được từ chung'); oks := oks || false; notes := array_append(notes, 'insert succeeded');
  exception when insufficient_privilege then
    names := array_append(names, 'Người học không thêm được từ chung'); oks := oks || true; notes := notes || sqlerrm;
  end;

  update public.grammar_lessons set title = title where id = shared_lesson;
  get diagnostics cnt = row_count;
  names := array_append(names, 'Người học không sửa được bài ngữ pháp'); oks := oks || (cnt = 0); notes := notes || format('rows updated=%s', cnt);

  begin
    update public.profiles set role = 'admin' where id = a;
    names := array_append(names, 'Người học không tự nâng role'); oks := oks || false; notes := array_append(notes, 'update succeeded');
  exception when insufficient_privilege then
    names := array_append(names, 'Người học không tự nâng role'); oks := oks || true; notes := notes || sqlerrm;
  end;

  begin
    insert into public.words (owner_id, term, meaning_vi) values (a, 'rls-check-own', 'thẻ riêng');
    names := array_append(names, 'Người học tạo được thẻ riêng'); oks := oks || true; notes := array_append(notes, 'insert ok');
  exception when others then
    names := array_append(names, 'Người học tạo được thẻ riêng'); oks := oks || false; notes := notes || sqlerrm;
  end;

  begin -- identity column: also proves no extra sequence grant is needed
    insert into public.exercise_attempts (user_id, exercise_id, answer, is_correct)
    values (a, (select id from public.grammar_exercises limit 1), 'x', false);
    names := array_append(names, 'A ghi được lần làm bài của mình'); oks := oks || true; notes := array_append(notes, 'insert ok');
  exception when others then
    names := array_append(names, 'A ghi được lần làm bài của mình'); oks := oks || false; notes := notes || sqlerrm;
  end;

  -- ===== as learner B =====
  perform set_config('request.jwt.claims', json_build_object('sub', b, 'role', 'authenticated')::text, true);

  select count(*) into cnt from public.words where owner_id = a;
  names := array_append(names, 'B không thấy thẻ riêng của A'); oks := oks || (cnt = 0); notes := notes || format('rows=%s', cnt);

  -- ===== as admin =====
  perform set_config('request.jwt.claims', json_build_object('sub', adm, 'role', 'authenticated')::text, true);

  update public.words set term = term where id = shared_word; -- no-op change, real row untouched
  get diagnostics cnt = row_count;
  names := array_append(names, 'Admin sửa được từ chung'); oks := oks || (cnt = 1); notes := notes || format('rows updated=%s', cnt);

  select count(*) into cnt from public.profiles where id in (a, b);
  names := array_append(names, 'Admin đọc được hồ sơ mọi người'); oks := oks || (cnt = 2); notes := notes || format('rows=%s', cnt);

  -- ===== not signed in =====
  execute 'reset role';
  perform set_config('request.jwt.claims', '', true);
  execute 'set local role anon';
  begin
    select count(*) into cnt from public.words;
    names := array_append(names, 'Chưa đăng nhập không đọc được nội dung'); oks := oks || (cnt = 0); notes := notes || format('rows=%s', cnt);
  exception when insufficient_privilege then
    names := array_append(names, 'Chưa đăng nhập không đọc được nội dung'); oks := oks || true; notes := notes || sqlerrm;
  end;

  -- ===== back to postgres: clean up and write results =====
  execute 'reset role';
  delete from auth.users where id in (a, b, adm);
  insert into rls_results select i, names[i], oks[i], notes[i] from generate_subscripts(names, 1) as i;
end;
$$;

select n, check_name, passed, detail from rls_results order by n;
