-- 20261223180000_l3_rating_one_to_five
-- What:  Learner L3 ratings may be a number from 1 to 5 (up to two decimals). The four earlier words are still accepted.
-- Why:   Sandra, 23 Dec 2026: rate L3 on 1-5 so it can be compared with the target rating set in Training Design.
-- Scope: SHARED DATABASE. Replaces one check on session_activity_progress.rating. No record, function or access rule
--        changes. Live keeps working with the four words.
-- Date:  2026-12-23. Approval and applied status: docs/STATUS.md.
-- Rollback: 20261223180000_l3_rating_one_to_five_ROLLBACK.sql
begin;
set local lock_timeout = '5s';
alter table public.session_activity_progress drop constraint session_activity_progress_rating_check;
alter table public.session_activity_progress add constraint session_activity_progress_rating_check
  check (rating in ('Significantly Improved','Improved','No Change','Declined') or rating ~ '^([1-4](\.[0-9]{1,2})?|5(\.0{1,2})?)$');
commit;
