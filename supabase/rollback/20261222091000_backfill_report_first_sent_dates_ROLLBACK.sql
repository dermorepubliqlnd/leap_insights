begin;
update public.training_reports r set email_sent_on = null, submitted_at = null
  from public.training_sessions s
 where s.id = r.session_id and s.code in ('TS-2026-096','TS-2026-097','TS-2026-100','TS-2026-101');
commit;
