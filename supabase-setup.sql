-- Run this SQL in Supabase SQL Editor.
-- Supabase Auth stores password hashes; do not create a plaintext password column.

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  role text not null default 'user' check (role in ('user', 'admin')),
  created_at timestamptz not null default now()
);

create table if not exists public.verification_submissions (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  email text not null,
  name_hash text not null check (length(name_hash) = 64),
  created_at timestamptz not null default now()
);

alter table public.profiles enable row level security;
alter table public.verification_submissions enable row level security;

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'admin'
  );
$$;

create or replace function public.create_profile_for_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, role)
  values (new.id, 'user')
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created_profile on auth.users;
create trigger on_auth_user_created_profile
after insert on auth.users
for each row execute procedure public.create_profile_for_new_user();

drop policy if exists "Users can read own profile, admins can read all" on public.profiles;
create policy "Users can read own profile, admins can read all"
on public.profiles for select to authenticated
using (id = auth.uid() or public.is_admin());

drop policy if exists "Users can insert own verification" on public.verification_submissions;
create policy "Users can insert own verification"
on public.verification_submissions for insert to authenticated
with check (
  user_id = auth.uid()
  and lower(email) = lower(auth.jwt() ->> 'email')
);

drop policy if exists "Admins can read all verification submissions" on public.verification_submissions;
create policy "Admins can read all verification submissions"
on public.verification_submissions for select to authenticated
using (public.is_admin());

-- Data API access: allow signed-in users to reach these tables.
-- The RLS policies above still decide which rows they can use.
grant usage on schema public to authenticated;
revoke all on public.profiles, public.verification_submissions from anon, authenticated;
grant select on public.profiles to authenticated;
grant select, insert on public.verification_submissions to authenticated;

-- Create profiles for accounts that signed up before this script was run.
insert into public.profiles (id)
select id from auth.users
on conflict (id) do nothing;

-- After creating an account, promote a trusted user to admin in SQL Editor:
-- update public.profiles
-- set role = 'admin'
-- where id = (select id from auth.users where email = 'YOUR_ADMIN_EMAIL');
