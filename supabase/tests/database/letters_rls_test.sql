-- ---------------------------------------------------------------------------
-- Database security tests (pgTAP)
--
-- Run with: supabase test db
-- These tests exercise RLS, write protection, reply rules, device isolation,
-- the notification outbox grants and the dispatch RPCs.
-- ---------------------------------------------------------------------------
begin;

create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(57);

-- Fixtures ------------------------------------------------------------------
\set alice '00000000-0000-4000-8000-000000000001'
\set bob   '00000000-0000-4000-8000-000000000002'
\set carol '00000000-0000-4000-8000-000000000003'
\set dave  '00000000-0000-4000-8000-000000000004'

\set letter1 '00000000-0000-4000-8000-000000000101'
\set letter2 '00000000-0000-4000-8000-000000000102'
\set letter3 '00000000-0000-4000-8000-000000000103'
\set letter4 '00000000-0000-4000-8000-000000000104'
\set letter5 '00000000-0000-4000-8000-000000000105'
\set reply1  '00000000-0000-4000-8000-000000000201'
\set reply2  '00000000-0000-4000-8000-000000000202'

create or replace function pg_temp.create_user(
  p_id uuid,
  p_email text,
  p_username text,
  p_full_name text
)
returns void
language plpgsql
as $$
begin
  insert into auth.users (
    id, instance_id, aud, role, email, encrypted_password,
    email_confirmed_at, raw_app_meta_data, raw_user_meta_data,
    created_at, updated_at
  )
  values (
    p_id, '00000000-0000-0000-0000-000000000000',
    'authenticated', 'authenticated', p_email,
    crypt('test-password-123', gen_salt('bf')), now(),
    '{"provider":"email","providers":["email"]}'::jsonb,
    '{}'::jsonb, now(), now()
  );

  insert into public.profiles (id, username, full_name)
  values (p_id, p_username, p_full_name);
end;
$$;

create or replace function pg_temp.authenticate(p_id uuid)
returns void
language sql
as $$
  select set_config(
    'request.jwt.claims',
    json_build_object(
      'sub', p_id,
      'role', 'authenticated',
      'aud', 'authenticated'
    )::text,
    true
  );
  select set_config('request.jwt.claim.sub', p_id::text, true);
$$;

select pg_temp.create_user(:'alice', 'alice@example.test', 'alice', 'Alice Hart');
select pg_temp.create_user(:'bob', 'bob@example.test', 'bob', 'Bob Lane');
select pg_temp.create_user(:'carol', 'carol@example.test', 'carol', 'Carol Reed');

-- Alice and Bob are connected partners, so authenticated send/reply tests are
-- exercising a valid pair. Carol intentionally has no partner.
update public.profiles
set partner_id = case
  when id = :'alice' then :'bob'::uuid
  else :'alice'::uuid
end
where id in (:'alice', :'bob');

-- Root letters. The service role bypasses RLS, so these fixtures are valid.
insert into public.letters (id, sender_id, recipient_id, title, content)
values
  (:'letter1', :'alice', :'bob', 'A first letter', 'My dearest Bob.'),
  (:'letter2', :'bob', :'carol', 'A note for Carol', 'Carol, hello.'),
  (:'letter3', :'carol', :'alice', 'Alice, dear', 'I wrote this for you.'),
  (:'letter4', :'bob', :'alice', 'Thinking of you', 'A second letter.');

-- Schema --------------------------------------------------------------------
select has_table('public', 'profiles', 'profiles table exists');
select has_table('public', 'letters', 'letters table exists');
select has_table('public', 'user_devices', 'user_devices table exists');
select has_table('public', 'notification_events', 'notification_events table exists');
select has_function('public', 'claim_notification_event', array['uuid'], 'claim RPC exists');
select has_function('public', 'finish_notification_event', array['uuid', 'text', 'text'], 'finish RPC exists');
select is(
  (select bool_and(relrowsecurity) from pg_class
   where oid in (
     'public.profiles'::regclass,
     'public.letters'::regclass,
     'public.user_devices'::regclass,
     'public.notification_events'::regclass
   )),
  true,
  'RLS is enabled on every exposed table'
);
select is(
  (select public from storage.buckets where id = 'avatars'),
  true,
  'avatars bucket exists and is public for profile images'
);

-- Profile access ------------------------------------------------------------
select pg_temp.authenticate(:'alice');
set local role authenticated;
select is(
  (select count(*) from public.profiles where id = :'bob'),
  1::bigint,
  'an authenticated user can view another profile'
);
reset role;

select pg_temp.authenticate(:'bob');
set local role authenticated;
with changed as (
  update public.profiles set full_name = 'Hacked' where id = :'alice' returning 1
)
select is(
  (select count(*) from changed),
  0::bigint,
  'a user cannot update another user profile'
);

select pg_temp.authenticate(:'alice');
with changed as (
  update public.profiles set full_name = 'Alice Hart' where id = :'alice' returning 1
)
select is(
  (select count(*) from changed),
  1::bigint,
  'a user can update their own profile'
);
reset role;

-- Letter visibility ---------------------------------------------------------
select pg_temp.authenticate(:'alice');
set local role authenticated;
select is(
  (select count(*) from public.letters),
  3::bigint,
  'Alice sees only letters she sent or received'
);
select is(
  (select count(*) from public.letters where id = :'letter2'),
  0::bigint,
  'Alice cannot read a letter between Bob and Carol'
);
reset role;

select pg_temp.authenticate(:'carol');
set local role authenticated;
select is(
  (select count(*) from public.letters),
  2::bigint,
  'Carol sees only her two letters'
);
reset role;

-- Spoofed sender ------------------------------------------------------------
select pg_temp.authenticate(:'alice');
set local role authenticated;
select throws_ok(
  format(
    $sql$insert into public.letters (sender_id, recipient_id, title, content)
         values (%L, %L, 'Spoofed', 'Not from Alice')$sql$,
    :'bob', :'alice'
  ),
  '42501',
  null,
  'a user cannot insert a letter with another sender id'
);
select lives_ok(
  format(
    $sql$insert into public.letters (id, sender_id, recipient_id, title, content)
         values (%L, %L, %L, 'Hello Bob', 'One more letter.')$sql$,
    :'letter5', :'alice', :'bob'
  ),
  'a user can send a letter as themselves'
);
select throws_ok(
  format(
    $sql$insert into public.letters (sender_id, recipient_id, title, content)
         values (%L, %L, 'To myself', 'A loop.')$sql$,
    :'alice', :'alice'
  ),
  '23514',
  null,
  'a user cannot send a letter to themselves'
);
select is(
  (select count(*) from public.letters),
  4::bigint,
  'the new sent letter is visible to its sender'
);
reset role;

-- Read state ----------------------------------------------------------------
select pg_temp.authenticate(:'alice');
set local role authenticated;
with changed as (
  update public.letters set is_read = true where id = :'letter1' returning 1
)
select is(
  (select count(*) from changed),
  0::bigint,
  'a sender cannot mark their own sent letter as read'
);
reset role;

select pg_temp.authenticate(:'bob');
set local role authenticated;
select throws_ok(
  format(
    $sql$update public.letters set title = 'Changed' where id = %L$sql$,
    :'letter1'
  ),
  '42501',
  null,
  'the recipient cannot rewrite a letter title'
);
with changed as (
  update public.letters set is_read = true where id = :'letter1' returning 1
)
select is(
  (select count(*) from changed),
  1::bigint,
  'the recipient can mark a letter as read'
);
select is(
  (select is_read and read_at is not null from public.letters where id = :'letter1'),
  true,
  'marking as read records read_at'
);
select lives_ok(
  format('select public.mark_letter_read(%L)', :'letter1'),
  'mark_letter_read is idempotent for the recipient'
);
select throws_ok(
  format('select public.mark_letter_read(%L)', :'letter2'),
  'P0002',
  null,
  'a sender cannot use mark_letter_read on their own letter'
);
reset role;

select pg_temp.authenticate(:'carol');
set local role authenticated;
select throws_ok(
  format('select public.mark_letter_read(%L)', :'letter1'),
  'P0002',
  null,
  'an unrelated user cannot mark a letter as read'
);
reset role;

-- Replies -------------------------------------------------------------------
select pg_temp.authenticate(:'bob');
set local role authenticated;
select lives_ok(
  format(
    $sql$insert into public.letters (id, sender_id, recipient_id, title, content, reply_to_id)
         values (%L, %L, %L, 'Re: A first letter', 'Bob replies.', %L)$sql$,
    :'reply1', :'bob', :'alice', :'letter1'
  ),
  'the recipient can reply to the current turn'
);
select is(
  (select reply_to_id from public.letters where id = :'reply1'),
  :'letter1'::uuid,
  'a reply is stored against the thread root'
);
select throws_ok(
  format(
    $sql$insert into public.letters (sender_id, recipient_id, title, content, reply_to_id)
         values (%L, %L, 'Re: Re: A first letter', 'Bob again.', %L)$sql$,
    :'bob', :'alice', :'letter1'
  ),
  '42501',
  null,
  'a user cannot send two replies in a row'
);
reset role;

select pg_temp.authenticate(:'alice');
set local role authenticated;
select lives_ok(
  format(
    $sql$insert into public.letters (id, sender_id, recipient_id, title, content, reply_to_id)
         values (%L, %L, %L, 'Re: A first letter', 'Alice replies.', %L)$sql$,
    :'reply2', :'alice', :'bob', :'reply1'
  ),
  'a user can reply to a nested reply in the thread'
);
select is(
  (select reply_to_id from public.letters where id = :'reply2'),
  :'letter1'::uuid,
  'nested replies are normalised to the thread root'
);
reset role;

select pg_temp.authenticate(:'carol');
set local role authenticated;
select throws_ok(
  format(
    $sql$insert into public.letters (sender_id, recipient_id, title, content, reply_to_id)
         values (%L, %L, 'Intruder', 'Hello?', %L)$sql$,
    :'carol', :'bob', :'letter1'
  ),
  '42501',
  null,
  'a user outside the thread cannot reply'
);
reset role;

select pg_temp.authenticate(:'bob');
set local role authenticated;
select throws_ok(
  format(
    $sql$insert into public.letters (sender_id, recipient_id, title, content, reply_to_id)
         values (%L, %L, 'Wrong person', 'Hello?', %L)$sql$,
    :'bob', :'carol', :'letter1'
  ),
  '42501',
  null,
  'a reply must be addressed to the other thread participant'
);
select throws_ok(
  format(
    $sql$insert into public.letters (sender_id, recipient_id, title, content, reply_to_id)
         values (%L, %L, 'Missing', 'Hello?', %L)$sql$,
    :'bob', :'alice', '00000000-0000-4000-8000-000000009999'
  ),
  'P0002',
  null,
  'a reply to a missing letter is rejected'
);
reset role;

-- Device tokens -------------------------------------------------------------
select pg_temp.authenticate(:'alice');
set local role authenticated;
select lives_ok(
  $$select public.register_device_token('test-device-token-000000000001', 'android')$$,
  'a user can register their device token'
);
select is(
  (select count(*) from public.user_devices),
  1::bigint,
  'the device token is visible to its owner'
);
select throws_ok(
  format(
    $sql$insert into public.user_devices (user_id, fcm_token, platform)
         values (%L, 'test-device-token-000000000002', 'ios')$sql$,
    :'bob'
  ),
  '42501',
  null,
  'a user cannot register a device for somebody else'
);
reset role;

select pg_temp.authenticate(:'bob');
set local role authenticated;
select is(
  (select count(*) from public.user_devices),
  0::bigint,
  'device tokens are not visible to other users'
);
select lives_ok(
  $$select public.register_device_token('test-device-token-000000000001', 'android')$$,
  'signing in on a device transfers the token to the new owner'
);
select is(
  (select count(*) from public.user_devices),
  1::bigint,
  'the transferred token belongs to the new user'
);
reset role;

select pg_temp.authenticate(:'alice');
set local role authenticated;
select lives_ok(
  $$select public.remove_device_token('test-device-token-000000000001')$$,
  'a user cannot remove a token now owned by somebody else'
);
select is(
  (select count(*) from public.user_devices),
  0::bigint,
  'the original owner no longer sees the transferred token'
);
reset role;

select pg_temp.authenticate(:'bob');
set local role authenticated;
select lives_ok(
  $$select public.remove_device_token('test-device-token-000000000001')$$,
  'the current owner can remove their token'
);
select is(
  (select count(*) from public.user_devices),
  0::bigint,
  'removing a token clears it for the owner'
);
reset role;

-- Notification outbox -------------------------------------------------------
select is(
  (select count(*) from public.notification_events),
  15::bigint,
  'each published letter enqueues content, delivery and read-receipt events'
);
select is(
  (select kind from public.notification_events
   where letter_id = :'reply1' and kind = 'reply'),
  'reply',
  'reply letters enqueue reply notifications'
);
select is(
  (select kind from public.notification_events
   where letter_id = :'letter5' and kind = 'letter'),
  'letter',
  'root letters enqueue letter notifications'
);
select is(
  (select count(*) from public.notification_events
   where letter_id = :'letter1' and kind = 'opened'),
  1::bigint,
  'opening a letter enqueues exactly one read-receipt event'
);

select pg_temp.authenticate(:'alice');
set local role authenticated;
select throws_ok(
  'select count(*) from public.notification_events',
  '42501',
  null,
  'app users cannot read the notification outbox'
);
select throws_ok(
  format('select public.claim_notification_event(%L)', :'letter1'),
  '42501',
  null,
  'app users cannot claim notification events'
);
reset role;

select ok(
  (select status = 'processing' and attempts = 1
   from public.claim_notification_event(
     (select id from public.notification_events order by created_at limit 1)
   )),
  'the service role can claim a pending event exactly once'
);
select is(
  public.finish_notification_event(
    (select id from public.notification_events order by created_at limit 1),
    'sent',
    null
  ),
  true,
  'the service role can complete a claimed event'
);

-- Summary RPCs and profile constraints --------------------------------------
select pg_temp.authenticate(:'alice');
set local role authenticated;
select is(
  (public.get_home_summary() ->> 'unread_count')::int,
  3,
  'home summary counts unread received letters'
);
select is(
  (public.get_home_summary() ->> 'sent_count')::int,
  3,
  'home summary counts sent letters'
);
select is(
  jsonb_array_length(public.get_home_summary() -> 'recent_received'),
  3,
  'home summary returns recent received letters'
);
select is(
  (public.get_letter_stats() ->> 'unread')::int,
  3,
  'profile stats count unread letters'
);
reset role;

insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data,
  created_at, updated_at
)
values (
  :'dave', '00000000-0000-0000-0000-000000000000',
  'authenticated', 'authenticated', 'dave@example.test',
  crypt('test-password-123', gen_salt('bf')), now(),
  '{"provider":"email","providers":["email"]}'::jsonb,
  '{}'::jsonb, now(), now()
);

select throws_ok(
  format(
    $sql$insert into public.profiles (id, username) values (%L, 'alice')$sql$,
    :'dave'
  ),
  '23505',
  null,
  'usernames are unique'
);
select throws_ok(
  format(
    $sql$insert into public.profiles (id, username) values (%L, 'Not Valid!')$sql$,
    :'dave'
  ),
  '23514',
  null,
  'usernames must match the lowercase format constraint'
);

select * from finish();
rollback;
