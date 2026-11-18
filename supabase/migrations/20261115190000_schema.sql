-- Extensions used by the schema and notification dispatcher.
create extension if not exists pgcrypto with schema extensions;
create extension if not exists pg_trgm with schema extensions;
create extension if not exists pg_net with schema extensions;

create schema if not exists private;
revoke all on schema private from public;
grant usage on schema private to service_role;

-- ---------------------------------------------------------------------------
-- profiles
-- ---------------------------------------------------------------------------
create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  username text not null,
  full_name text,
  avatar_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint profiles_username_format
    check (username = lower(username) and username ~ '^[a-z0-9_]{3,24}$'),
  constraint profiles_full_name_length
    check (full_name is null or char_length(btrim(full_name)) between 1 and 80),
  constraint profiles_avatar_url_length
    check (avatar_url is null or char_length(avatar_url) <= 2048)
);

create unique index if not exists profiles_username_unique_idx
  on public.profiles (username);

create index if not exists profiles_username_trgm_idx
  on public.profiles using gin (username gin_trgm_ops);

-- ---------------------------------------------------------------------------
-- letters
-- ---------------------------------------------------------------------------
create table if not exists public.letters (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid not null references public.profiles (id) on delete cascade,
  recipient_id uuid not null references public.profiles (id) on delete cascade,
  title text not null,
  content text not null,
  theme_id text not null default 'classic',
  is_read boolean not null default false,
  read_at timestamptz,
  reply_to_id uuid references public.letters (id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint letters_no_self_send check (sender_id <> recipient_id),
  constraint letters_title_length
    check (char_length(btrim(title)) between 1 and 100),
  constraint letters_content_length
    check (char_length(btrim(content)) between 1 and 10000),
  constraint letters_theme_valid
    check (theme_id in ('classic', 'romantic', 'vintage', 'minimal')),
  constraint letters_not_self_reply
    check (reply_to_id is null or reply_to_id <> id),
  constraint letters_read_at_consistent
    check ((is_read and read_at is not null) or (not is_read and read_at is null))
);

create index if not exists letters_recipient_created_idx
  on public.letters (recipient_id, created_at desc);
create index if not exists letters_sender_created_idx
  on public.letters (sender_id, created_at desc);
create index if not exists letters_reply_to_idx
  on public.letters (reply_to_id)
  where reply_to_id is not null;

-- ---------------------------------------------------------------------------
-- user_devices
-- ---------------------------------------------------------------------------
create table if not exists public.user_devices (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  fcm_token text not null,
  platform text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint user_devices_token_length
    check (char_length(fcm_token) between 20 and 4096),
  constraint user_devices_platform_valid
    check (platform in ('android', 'ios')),
  constraint user_devices_token_unique unique (fcm_token)
);

create index if not exists user_devices_user_idx
  on public.user_devices (user_id);

-- ---------------------------------------------------------------------------
-- notification_events: transactional outbox for push notifications
-- ---------------------------------------------------------------------------
create table if not exists public.notification_events (
  id uuid primary key default gen_random_uuid(),
  letter_id uuid not null unique references public.letters (id) on delete cascade,
  recipient_id uuid not null references public.profiles (id) on delete cascade,
  kind text not null,
  status text not null default 'pending',
  attempts integer not null default 0,
  last_error text,
  created_at timestamptz not null default now(),
  processed_at timestamptz,
  constraint notification_events_kind_valid check (kind in ('letter', 'reply')),
  constraint notification_events_status_valid
    check (status in ('pending', 'processing', 'sent', 'failed', 'skipped')),
  constraint notification_events_attempts_non_negative check (attempts >= 0)
);

create index if not exists notification_events_pending_idx
  on public.notification_events (status, created_at)
  where status in ('pending', 'failed');

-- ---------------------------------------------------------------------------
-- Shared updated_at trigger
-- ---------------------------------------------------------------------------
create or replace function private.touch_updated_at()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists profiles_touch_updated_at on public.profiles;
create trigger profiles_touch_updated_at
  before update on public.profiles
  for each row execute function private.touch_updated_at();

drop trigger if exists user_devices_touch_updated_at on public.user_devices;
create trigger user_devices_touch_updated_at
  before update on public.user_devices
  for each row execute function private.touch_updated_at();
