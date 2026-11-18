-- Migration: Add bio and is_profile_completed to profiles table
-- Ensures case-insensitive username uniqueness and profile completion flags.

alter table public.profiles
  add column if not exists bio text,
  add column if not exists is_profile_completed boolean not null default false;

-- Add check constraint on bio length if not exists
do $$
begin
  if not exists (
    select 1 from pg_constraint where conname = 'profiles_bio_length'
  ) then
    alter table public.profiles
      add constraint profiles_bio_length
      check (bio is null or char_length(bio) <= 500);
  end if;
end $$;

-- Ensure case-insensitive unique index on username
drop index if exists profiles_username_unique_idx;
create unique index if not exists profiles_username_unique_idx
  on public.profiles (lower(username));

-- Ensure RLS is active and correct
alter table public.profiles enable row level security;

-- Authenticated users can view profiles
drop policy if exists "profiles readable by authenticated users" on public.profiles;
create policy "profiles readable by authenticated users"
  on public.profiles for select
  to authenticated
  using (true);

-- Users can only insert their own profile
drop policy if exists "profiles insert own" on public.profiles;
create policy "profiles insert own"
  on public.profiles for insert
  to authenticated
  with check (id = auth.uid());

-- Users can only update their own profile
drop policy if exists "profiles update own" on public.profiles;
create policy "profiles update own"
  on public.profiles for update
  to authenticated
  using (id = auth.uid())
  with check (id = auth.uid());
