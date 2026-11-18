-- ---------------------------------------------------------------------------
-- Row level security
-- ---------------------------------------------------------------------------
alter table public.profiles enable row level security;
alter table public.letters enable row level security;
alter table public.user_devices enable row level security;
alter table public.notification_events enable row level security;

-- Profiles: readable by signed-in users so recipients can be found. Only the
-- owner may create or change their own profile.
drop policy if exists "profiles readable by authenticated users" on public.profiles;
create policy "profiles readable by authenticated users"
  on public.profiles for select
  to authenticated
  using (true);

drop policy if exists "profiles insert own" on public.profiles;
create policy "profiles insert own"
  on public.profiles for insert
  to authenticated
  with check (id = auth.uid());

drop policy if exists "profiles update own" on public.profiles;
create policy "profiles update own"
  on public.profiles for update
  to authenticated
  using (id = auth.uid())
  with check (id = auth.uid());

-- Letters: visible only to sender and recipient.
drop policy if exists "letters readable by participants" on public.letters;
create policy "letters readable by participants"
  on public.letters for select
  to authenticated
  using (sender_id = auth.uid() or recipient_id = auth.uid());

drop policy if exists "letters insert as sender" on public.letters;
create policy "letters insert as sender"
  on public.letters for insert
  to authenticated
  with check (sender_id = auth.uid());

-- Only recipients may update, and a trigger restricts the update to is_read.
drop policy if exists "letters recipient updates" on public.letters;
create policy "letters recipient updates"
  on public.letters for update
  to authenticated
  using (recipient_id = auth.uid())
  with check (recipient_id = auth.uid());

-- No delete policies: letters and conversations are kept.

-- Device tokens belong to one user and are never visible to anyone else.
drop policy if exists "devices select own" on public.user_devices;
create policy "devices select own"
  on public.user_devices for select
  to authenticated
  using (user_id = auth.uid());

drop policy if exists "devices insert own" on public.user_devices;
create policy "devices insert own"
  on public.user_devices for insert
  to authenticated
  with check (user_id = auth.uid());

drop policy if exists "devices update own" on public.user_devices;
create policy "devices update own"
  on public.user_devices for update
  to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

drop policy if exists "devices delete own" on public.user_devices;
create policy "devices delete own"
  on public.user_devices for delete
  to authenticated
  using (user_id = auth.uid());

-- notification_events intentionally has RLS enabled with no policies. Only the
-- service role and the security-definer trigger can touch it.
