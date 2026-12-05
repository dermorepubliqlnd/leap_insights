-- ROLLBACK for 20261206090000_eval_series_ids
--
-- Removes the trigger and helper functions. It deliberately does NOT strip the seriesId keys that
-- were added: they are additive, harmless to every existing code path, and removing them would
-- destroy the identity that links a baseline to its reassessments. If a program is later re-saved
-- without the trigger in place, its items simply keep the IDs they already have.
--
-- If the IDs genuinely must go, do it as a separate, deliberate migration with the owner's
-- approval -- not as a rollback step.

begin;
drop trigger if exists trg_lp_zz_eval_series_ids on public.learning_programs;
drop function if exists public.lp_fill_eval_series_ids();
drop function if exists public.lp_eval_config_series_ids(jsonb);
drop function if exists public.lp_add_series_ids(jsonb);
commit;
