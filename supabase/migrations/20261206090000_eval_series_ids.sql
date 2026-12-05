-- 20261206090000_eval_series_ids
-- What:  Gives every evaluation item a STABLE IDENTITY (`seriesId`) that survives revisions and new
--        versions, so a baseline and its reassessments are provably the same measure.
--          (a) public.lp_add_series_ids(jsonb)        - adds seriesId to array items that lack one
--          (b) public.lp_eval_config_series_ids(jsonb) - the same for evaluation_config.l3/.l4 items
--          (c) public.lp_fill_eval_series_ids()        - BEFORE INSERT/UPDATE trigger that fills gaps
--          (d) one-time backfill of all existing rows
-- Why:   Stage 2 (docs/TRAINING_DESIGN_STAGE2.md). Without this, "the same measure at three points"
--        is three rows with similar names and comparative reporting degrades to string-matching.
--        Approved by Sandra Barlao, 2026-12-05 ("do ID migration").
--
-- NOT PREVIEW-GATED, deliberately. This adds identity, not a rule: no behaviour changes on either
-- channel, nothing is refused that was allowed before, and both channels need the same IDs for the
-- measure to stay comparable. Gating it would give Live and Preview divergent identities.
--
-- TRIGGER ORDER MATTERS. Triggers fire alphabetically, and
-- `learning_program_used_content_lock` raises when new.assessments or new.evaluation_config differs
-- from old on an in-use active program. The new trigger is named `trg_lp_zz_eval_series_ids` so it
-- runs AFTER that lock: the lock compares the row before any seriesId is added, so an ordinary save
-- that changed nothing is never mistaken for an evaluation change.
--
-- The backfill runs with user triggers disabled inside the transaction, so archived and in-use
-- programs are covered too. DDL is transactional in PostgreSQL, so a failure restores them.
--
-- Date:  2026-12-05 - Approved by: Sandra Barlao ("do ID migration")
--        APPLIED 2026-12-05 to the production project, after a full dry run in a rolled-back
--        transaction (10 behaviour checks, all passing). Verified afterwards: 26 assessment items
--        carry an id, 0 missing, 0 duplicates, 0 L3/L4 items missing one, trigger installed.
--        Regression-tested: an ordinary save on an ACTIVE program WITH implementations is still
--        allowed, i.e. learning_program_used_content_lock does not mistake the added ids for an
--        evaluation change.
-- Rollback: supabase/rollback/20261206090000_eval_series_ids_ROLLBACK.sql
-- Release: not applicable (ungated).

begin;
set local lock_timeout = '5s';

-- (a) ───────────────────────────────────────────────────────────────────────
create or replace function public.lp_add_series_ids(items jsonb)
returns jsonb language sql volatile set search_path = '' as $$
  select case when items is null then null else coalesce((
    select jsonb_agg(
      case when nullif(e->>'seriesId','') is null
           then e || jsonb_build_object('seriesId', gen_random_uuid()::text)
           else e end
      order by ord)
    from jsonb_array_elements(items) with ordinality t(e, ord)
  ), '[]'::jsonb) end;
$$;

-- (b) ───────────────────────────────────────────────────────────────────────
create or replace function public.lp_eval_config_series_ids(cfg jsonb)
returns jsonb language plpgsql volatile set search_path = '' as $$
declare out_cfg jsonb := cfg; lvl text;
begin
  if cfg is null then return null; end if;
  foreach lvl in array array['l3','l4'] loop
    if jsonb_typeof(out_cfg -> lvl -> 'items') = 'array' then
      out_cfg := jsonb_set(out_cfg, array[lvl,'items'],
                           public.lp_add_series_ids(out_cfg -> lvl -> 'items'));
    end if;
  end loop;
  return out_cfg;
end;
$$;

-- (c) ───────────────────────────────────────────────────────────────────────
create or replace function public.lp_fill_eval_series_ids()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  new.assessments := public.lp_add_series_ids(new.assessments);
  new.evaluation_config := public.lp_eval_config_series_ids(new.evaluation_config);
  return new;
end;
$$;

drop trigger if exists trg_lp_zz_eval_series_ids on public.learning_programs;
create trigger trg_lp_zz_eval_series_ids
  before insert or update on public.learning_programs
  for each row execute function public.lp_fill_eval_series_ids();

-- (d) one-time backfill ─────────────────────────────────────────────────────
alter table public.learning_programs disable trigger user;

update public.learning_programs
   set assessments       = public.lp_add_series_ids(assessments),
       evaluation_config = public.lp_eval_config_series_ids(evaluation_config)
 where assessments is not null or evaluation_config is not null;

alter table public.learning_programs enable trigger user;

commit;
