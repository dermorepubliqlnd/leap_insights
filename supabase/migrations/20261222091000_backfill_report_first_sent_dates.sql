-- 20261222091000_backfill_report_first_sent_dates
-- What:  Fills the first email date on the four December reports left without one.
-- Why:   See 20261222090000. The trainer's confirmed date was saved in email_last_sent_on, but the
--        first date (email_sent_on), which the Report SLA reads, was never stamped.
--        TS-2026-101 sent Dec 16 | TS-2026-100 sent Dec 20 | TS-2026-097 sent Dec 9 | TS-2026-096 sent Dec 18
--        TS-2026-100 was reopened on Dec 22 to correct its L2 scores. Run this BEFORE it is
--        resubmitted, or the resend date becomes its first date and it scores as late.
-- Order: run after 20261222090000, in the Supabase SQL Editor.
-- Date:  2026-12-22 - Approved by: Sandra Barlao (22 Dec 2026). Applied status: docs/STATUS.md.

begin;
do $$
declare n integer;
begin
  update public.training_reports r
     set email_sent_on = r.email_last_sent_on,
         submitted_at  = case when r.status in ('submitted','approved')
                              then r.email_last_sent_on::timestamp at time zone 'Asia/Manila'
                              else r.submitted_at end
    from public.training_sessions s
   where s.id = r.session_id
     and s.code in ('TS-2026-096','TS-2026-097','TS-2026-100','TS-2026-101')
     and r.email_sent_on is null
     and r.email_last_sent_on is not null;
  get diagnostics n = row_count;
  if n <> 4 then raise exception 'Expected 4 reports, matched %. Nothing was changed.', n; end if;
end $$;
commit;
