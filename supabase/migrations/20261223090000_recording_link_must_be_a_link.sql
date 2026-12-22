-- 20261223090000_recording_link_must_be_a_link
-- What:  A trainer-led session (ILT, VILT) accepts only a real link, starting with http:// or https://, as its
--        recording link. Text such as "N/A" is refused.
-- Why:   Sandra, 23 Dec 2026 ("ok fix please"). Any text counted as a recording, so typing "N/A" skipped the
--        Recording Exemption approval.
-- Not changed: every existing record, including the two older sessions with "N/A" (TS-2026-029, TS-2026-045):
--        the check runs only when the link itself is changed. Blank is still accepted here; delivery still needs a
--        link or an approved exemption (20261222170000). Self-led, External and Ad-hoc use this column for other
--        documents and are not checked.
-- Scope: SHARED DATABASE, so Live and Preview.
-- Date:  2026-12-23 - Approved by Sandra 23 Dec 2026 ("yes please"). Applied status: docs/STATUS.md.
-- Rollback: 20261223090000_recording_link_must_be_a_link_ROLLBACK.sql

begin;
set local lock_timeout = '5s';

create or replace function private.require_real_recording_link()
returns trigger language plpgsql set search_path = '' as $$
begin
  if new.delivery_type in ('ILT','VILT')
     and nullif(btrim(new.recording_link),'') is not null
     and (tg_op = 'INSERT' or new.recording_link is distinct from old.recording_link)
     and btrim(new.recording_link) !~* '^https?://[^[:space:]]' then
    raise exception 'Enter a full recording link that starts with https://. If the session was not recorded, request a recording exemption instead.'
      using errcode = '23514';
  end if;
  return new;
end $$;
revoke all on function private.require_real_recording_link() from public;

drop trigger if exists trg_require_real_recording_link on public.training_sessions;
create trigger trg_require_real_recording_link before insert or update on public.training_sessions
  for each row execute function private.require_real_recording_link();

commit;
