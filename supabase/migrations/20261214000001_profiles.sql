-- Profiles: one row per auth user, created automatically on sign-up.

create table public.profiles (
  id            uuid primary key references auth.users (id) on delete cascade,
  display_name  text,
  role          text not null default 'learner' check (role in ('learner', 'admin')),
  timezone      text not null default 'Asia/Ho_Chi_Minh',
  reminder_time time,
  created_at    timestamptz not null default now()
);

alter table public.profiles enable row level security;

-- Create the profile when a new account is created.
create function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'display_name', split_part(new.email, '@', 1)));
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- True when the signed-in user is an admin. security definer so policies on profiles can call it without recursion.
create function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.profiles where id = auth.uid() and role = 'admin');
$$;

create policy "profiles: read own, admin reads all"
  on public.profiles for select to authenticated
  using (id = auth.uid() or public.is_admin());

create policy "profiles: update own"
  on public.profiles for update to authenticated
  using (id = auth.uid())
  with check (id = auth.uid());

-- Users may edit only these columns of their own profile; role can only be changed by SQL/dashboard.
revoke insert, update, delete on public.profiles from anon, authenticated;
grant update (display_name, timezone, reminder_time) on public.profiles to authenticated;
