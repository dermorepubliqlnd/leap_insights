-- Rollback for 20261223180000_l3_rating_one_to_five: only the four words again.
-- It stops, changing nothing, if a 1-5 rating has already been saved.
begin;
set local lock_timeout = '5s';
alter table public.session_activity_progress drop constraint session_activity_progress_rating_check;
alter table public.session_activity_progress add constraint session_activity_progress_rating_check
  check (rating in ('Significantly Improved','Improved','No Change','Declined'));
commit;
