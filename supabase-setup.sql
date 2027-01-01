-- NOW ENJOY: public verification submissions + admin-only viewing.
-- Run this complete script in Supabase SQL Editor.

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  role text not null default 'user' check (role in ('user', 'admin')),
  created_at timestamptz not null default now()
);

create table if not exists public.verification_submissions (
  id bigint generated always as identity primary key,
  user_id uuid references auth.users(id) on delete set null,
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

-- Ensure users who already existed get a profile row.
insert into public.profiles (id)
select id from auth.users
on conflict (id) do nothing;

-- Profiles: users may read their own role; admins may read all profiles.
drop policy if exists "Users can read own profile, admins can read all" on public.profiles;
drop policy if exists "Users read own profile or admin reads all" on public.profiles;
create policy "Users read own profile or admin reads all"
on public.profiles for select to authenticated
using (id = auth.uid() or public.is_admin());

-- Submissions: anyone may INSERT a public form submission. Anonymous inserts
-- must not attach an auth user id; signed-in inserts may attach only themselves.
drop policy if exists "Users can insert own verification" on public.verification_submissions;
drop policy if exists "Anyone can insert verification" on public.verification_submissions;
drop policy if exists "Public can submit verification" on public.verification_submissions;
create policy "Public can submit verification"
on public.verification_submissions for insert to anon, authenticated
with check (user_id is null or user_id = auth.uid());

-- Only authenticated admins can read submissions. No public update/delete policy.
drop policy if exists "Admins can read all verification submissions" on public.verification_submissions;
drop policy if exists "Admin only reads submissions" on public.verification_submissions;
create policy "Admin only reads submissions"
on public.verification_submissions for select to authenticated
using (public.is_admin());

-- Explicit grants; RLS remains the actual row-level security boundary.
grant usage on schema public to anon, authenticated;
revoke all on public.profiles, public.verification_submissions from anon, authenticated;
grant select on public.profiles to authenticated;
grant insert on public.verification_submissions to anon, authenticated;
grant select on public.verification_submissions to authenticated;

-- Promote your chosen account only after it has signed up and confirmed email.
-- Replace the email below with the exact admin email, then run separately:
-- update public.profiles
-- set role = 'admin'
-- where id = (select id from auth.users where email = 'YOUR_ADMIN_EMAIL');
