-- ---------------------------------------------------------------------------
-- Fix: recover letters stuck behind the partner-scoped RLS policy.
--
-- Symptom: sending a letter succeeds (RPC returns the new id) but the follow-up
-- SELECT returns no rows, so the client reports "Letter <id> not found after
-- send." Root cause: the letter's partnership_id is NULL (or out of sync with
-- the sender's profile), so the partner-scoped read policy hides it even
-- though the sender is a participant.
--
-- This happens for couples who connected before partnership_id was introduced
-- (or whose profile row never got a partnership_id), so the backfill in
-- 20261128120000_partner_scoped_letters.sql missed them.
--
-- Fix:
--   1. Copy partnership_id from a connected partner that already has one.
--   2. Generate a shared partnership_id for connected couples where BOTH are
--      still missing it.
--   3. Backfill letters whose partnership_id is NULL but whose sender is
--      connected.
--   4. Relax the read policy so a participant can always read a letter whose
--      partnership_id is NULL (legacy/orphaned rows), while still hiding
--      letters whose partnership_id is set and no longer matches (i.e. after
--      a disconnect).
-- ---------------------------------------------------------------------------

-- 1. Copy partnership_id from a connected partner that already has one.
update public.profiles p
set partnership_id = pp.partnership_id
from public.profiles pp
where p.partner_id = pp.id
  and p.partnership_id is null
  and pp.partnership_id is not null;

-- 2. Generate a shared partnership_id for connected couples where both are
--    still missing it.
with connected as (
  select id, partner_id
  from public.profiles
  where partner_id is not null
    and partnership_id is null
),
pairs as (
  select connected.id as user_id,
         connected.partner_id,
         gen_random_uuid() as partnership_id
  from connected
  where connected.id < connected.partner_id
)
update public.profiles p
set partnership_id = pairs.partnership_id
from pairs
where p.id = pairs.user_id or p.id = pairs.partner_id;

-- 3. Backfill letters that have no partnership_id but whose sender is connected.
update public.letters l
set partnership_id = p.partnership_id
from public.profiles p
where l.sender_id = p.id
  and l.partnership_id is null
  and p.partnership_id is not null;

-- 4. Relax the read policy to tolerate NULL partnership_id (legacy rows) while
--    still hiding letters whose partnership_id is set and no longer matches.
drop policy if exists "letters readable by participants" on public.letters;
create policy "letters readable by participants"
  on public.letters for select
  to authenticated
  using (
    (sender_id = auth.uid() or recipient_id = auth.uid())
    and (status <> 'draft' or sender_id = auth.uid())
    and (
      partnership_id is null
      or partnership_id = (select partnership_id from public.profiles where id = auth.uid())
    )
  );
