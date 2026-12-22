-- 20261222120000_minor_revisions_follow_revision_rules
-- What:  The database lock on a published program that already has sessions now follows
--        Settings > Lists > Revision Rules instead of a fixed list written on 15 Oct.
--        MINOR rules (today: rename, reorder within a part, learning method, duration) can be saved
--        as a logged minor revision. MAJOR and LOCKED rules still need a new version: activities
--        added or removed, scores, timing, evaluator, completion requirement, evaluation added or
--        removed. Delivery type, delivery parts, topics moved between parts and L3 on/off always do.
-- Why:   Sandra, 18 Dec: a duration change and fixing assessment wording are minor. The app has
--        allowed them since v5.53, but this function still refused the save.
-- Also:  the program duration must equal the total of its agenda, so the two cannot drift apart;
--        evaluation changes must be logged as a revision, as title and agenda changes already were.
-- Unchanged: Setup Mode, draft programs, programs without sessions, revision history and
--        contributor rules. Booked sessions keep their own copy.
-- Stricter in one place: a changed completion requirement on an agenda topic used to pass here. It is
--        MAJOR in Revision Rules, so it is now refused, as the app already does.
-- Scope: SHARED DATABASE (Live and Preview). Live v5.25 decides by its own older rules first, and
--        still asks for a new version when a duration or an evaluation changes.
-- Date:  2026-12-22 - Approved by: Sandra Barlao (22 Dec 2026). Applied status: docs/STATUS.md.
-- Rollback: 20261222120000_minor_revisions_follow_revision_rules_ROLLBACK.sql

begin;
set local lock_timeout = '5s';

do $guard$
begin
  if (select md5(regexp_replace(prosrc,'\s+','','g')) from pg_proc where oid='public.lock_used_learning_program_content()'::regprocedure)
     is distinct from '77f7c5bbfc15bbf654afe51352a3e5da' then
    raise exception 'STOPPED, nothing changed: the live lock is not the version this file expects.'; end if;
end $guard$;

-- A rule counts only when it is set to Minor. The two fallbacks match the app's built-in answer for
-- a rule that is missing or that the app cannot detect.
create or replace function public.lp_rule_is_minor(p_key text) returns boolean
language sql stable set search_path = '' as $$
  select coalesce((select r.classification = 'minor' from public.change_rules r where r.key = p_key and r.detection <> 'none'),
                  p_key in ('activity_rename','activity_reorder_in','activity_method','activity_duration','activity_objectives'));
$$;

create or replace function public.lp_without_ids(v jsonb) returns jsonb
language plpgsql immutable set search_path = '' as $fn$
declare k text; x jsonb; r jsonb;
begin
  if jsonb_typeof(v) = 'object' then
    r := '{}'; for k, x in select * from jsonb_each(v) loop if k <> 'seriesId' then r := r || jsonb_build_object(k, public.lp_without_ids(x)); end if; end loop; return r;
  elsif jsonb_typeof(v) = 'array' then
    r := '[]'; for x in select * from jsonb_array_elements(v) loop r := r || jsonb_build_array(public.lp_without_ids(x)); end loop; return r;
  end if;
  return v;
end $fn$;

-- One row per evaluation item, reduced to what each Revision Rule looks at (same fields as the app).
create or replace function public.lp_eval_facts(assessments jsonb, cfg jsonb)
returns table(lvl text, pos bigint, name text, method text, score jsonb, timing jsonb, evaluator text, completion jsonb)
language sql immutable set search_path = '' as $fn$
  with src as (
    select 'l1' as lvl, x, ord from jsonb_array_elements(case
        when jsonb_typeof(cfg->'l1Items')='array' then cfg->'l1Items'
        when jsonb_typeof(cfg->'l1Requirement')='object' then jsonb_build_array(cfg->'l1Requirement')
        when cfg->'l1' = 'true' then '[{"completionCriteria":"completion"}]'::jsonb else '[]'::jsonb end) with ordinality t(x,ord)
    union all
    select 'l2', x, ord from jsonb_array_elements(case when jsonb_typeof(assessments)='array' then assessments else '[]'::jsonb end) with ordinality t(x,ord)
    union all
    select 'l3', x, ord from jsonb_array_elements(case when jsonb_typeof(cfg#>'{l3,items}')='array' then cfg#>'{l3,items}' else '[]'::jsonb end) with ordinality t(x,ord)
    union all
    select 'l4', x, ord from jsonb_array_elements(case when jsonb_typeof(cfg#>'{l4,items}')='array' then cfg#>'{l4,items}' else '[]'::jsonb end) with ordinality t(x,ord)
  )
  select lvl, ord,
    btrim(coalesce(case when lvl='l2' then x->>'name' else x->>'title' end,'')),
    case lvl when 'l1' then coalesce((select string_agg(m,',' order by m) from jsonb_array_elements_text(case when jsonb_typeof(x->'methods')='array' then x->'methods' else '[]'::jsonb end) m),'')
             when 'l3' then coalesce(x->>'method','') else '' end,
    case lvl when 'l2' then jsonb_build_array(coalesce(x->>'type',''),coalesce(x->>'pre','false'),coalesce(x->>'post','false'),nullif(x->>'passingScore','')::numeric,coalesce(x->>'retention','false'))
             when 'l4' then jsonb_build_array(coalesce(x->>'measure',''),coalesce(x->>'baseline',''),coalesce(x->>'target',''),coalesce(x->>'unit','')) else 'null'::jsonb end,
    jsonb_build_array(coalesce(x->>'phase',''),
      case lvl when 'l1' then coalesce(x->>'daysBefore','')||'/'||coalesce(x->>'daysAfter','')
               when 'l2' then case when x->>'retention'='true' then coalesce(x->>'retentionDays','') else '' end
               when 'l3' then coalesce(nullif(x->>'daysAfter',''),'0')||'/'||coalesce(x->>'timing','')
               else coalesce(x->>'daysAfter','') end),
    case when lvl='l3' then coalesce(x->>'responsible','') else '' end,
    jsonb_build_array(coalesce(x->>'completionCriteria',''),coalesce(x->>'completionThreshold',''),coalesce(x->>'completionScale',''))
  from src;
$fn$;

-- Which Revision Rules a change touches.
create or replace function public.lp_design_changes(o_agenda jsonb, o_asm jsonb, o_cfg jsonb, n_agenda jsonb, n_asm jsonb, n_cfg jsonb)
returns table(rule_key text, label text)
language plpgsql stable set search_path = '' as $fn$
declare oa jsonb := coalesce(o_agenda,'[]'); na jsonb := coalesce(n_agenda,'[]');
begin
  if jsonb_array_length(na) > jsonb_array_length(oa) then rule_key:='activity_add'; label:='activities added'; return next; end if;
  if jsonb_array_length(na) < jsonb_array_length(oa) then rule_key:='activity_remove'; label:='activities removed'; return next; end if;
  -- not in the list, so always a new version
  if jsonb_array_length(na) = jsonb_array_length(oa) and (
       (select array_agg(coalesce(x->>'part','1') order by coalesce(x->>'part','1')) from jsonb_array_elements(na) x)
         is distinct from (select array_agg(coalesce(x->>'part','1') order by coalesce(x->>'part','1')) from jsonb_array_elements(oa) x)
       or exists(select 1 from jsonb_array_elements(oa) o join jsonb_array_elements(na) n on n->>'id' = o->>'id'
                 where coalesce(n->>'part','1') <> coalesce(o->>'part','1'))) then
    rule_key:='(always)'; label:='activities moved between delivery parts'; return next; end if;
  if (select array_agg(coalesce(x->>'duration','') order by coalesce(x->>'id',ord::text)) from jsonb_array_elements(na) with ordinality t(x,ord))
     is distinct from (select array_agg(coalesce(x->>'duration','') order by coalesce(x->>'id',ord::text)) from jsonb_array_elements(oa) with ordinality t(x,ord))
     and jsonb_array_length(na) = jsonb_array_length(oa) then
    rule_key:='activity_duration'; label:='activity duration changed'; return next; end if;
  if exists(select 1 from jsonb_array_elements(oa) o join jsonb_array_elements(na) n on n->>'id' = o->>'id'
            where jsonb_build_array(coalesce(n->>'completionCriteria',''),coalesce(n->>'completionThreshold',''),coalesce(n->>'completionScale',''))
               <> jsonb_build_array(coalesce(o->>'completionCriteria',''),coalesce(o->>'completionThreshold',''),coalesce(o->>'completionScale','')))
     or exists(select 1 from public.lp_eval_facts(o_asm,o_cfg) o join public.lp_eval_facts(n_asm,n_cfg) n using (lvl,pos) where o.completion <> n.completion) then
    rule_key:='activity_completion'; label:='completion requirement changed'; return next; end if;
  if (select jsonb_agg(c order by l) from (select lvl l, count(*) c from public.lp_eval_facts(o_asm,o_cfg) group by 1 union all select v,0 from unnest(array['l1','l2','l3','l4']) v where not exists(select 1 from public.lp_eval_facts(o_asm,o_cfg) f where f.lvl=v)) q)
     is distinct from
     (select jsonb_agg(c order by l) from (select lvl l, count(*) c from public.lp_eval_facts(n_asm,n_cfg) group by 1 union all select v,0 from unnest(array['l1','l2','l3','l4']) v where not exists(select 1 from public.lp_eval_facts(n_asm,n_cfg) f where f.lvl=v)) q)
     or coalesce(o_cfg#>>'{l3,enabled}','false') <> coalesce(n_cfg#>>'{l3,enabled}','false')
     or coalesce(o_cfg#>>'{l4,enabled}','false') <> coalesce(n_cfg#>>'{l4,enabled}','false') then
    rule_key:='activity_level'; label:='evaluations added, removed or switched'; return next; end if;
  return query
    select k.rule_key, k.label from (
      select bool_or(o.name <> n.name) a, bool_or(o.method <> n.method) b, bool_or(o.score <> n.score) c, bool_or(o.timing <> n.timing) d, bool_or(o.evaluator <> n.evaluator) e
        from public.lp_eval_facts(o_asm,o_cfg) o join public.lp_eval_facts(n_asm,n_cfg) n using (lvl,pos)) f,
      lateral (values ('activity_rename','evaluation renamed',f.a),('activity_method','evaluation method changed',f.b),('activity_score','evaluation score or measure changed',f.c),
                      ('activity_timing','evaluation timing changed',f.d),('activity_evaluator','evaluator changed',f.e)) k(rule_key,label,hit)
     where k.hit;
end $fn$;

create or replace function public.lock_used_learning_program_content()
returns trigger
language plpgsql
set search_path = pg_catalog, public
as $$
declare
  used boolean;
  paused boolean;
  today date := (now() at time zone 'Asia/Manila')::date;
  e jsonb;
  m jsonb;
  old_total numeric;
  new_total numeric;
  blocked text;
begin
  if new.revision is distinct from old.revision or new.revision_history is distinct from old.revision_history then
    if new.revision <> old.revision + 1
       or jsonb_array_length(new.revision_history) <> jsonb_array_length(old.revision_history) + 1
       or (new.revision_history - (jsonb_array_length(new.revision_history) - 1)) <> old.revision_history
       or nullif(btrim(coalesce(new.revision_history->-1->>'note', '')), '') is null then
      raise exception 'Revision history can only be extended by one logged revision with a change note.' using errcode = '23514';
    end if;
  end if;

  for e in select x from jsonb_array_elements(coalesce(new.contributors, '[]'::jsonb)) x loop
    if nullif(e->>'endDate', '') is not null and nullif(e->>'startDate', '') is not null
       and (e->>'endDate')::date < (e->>'startDate')::date then
      raise exception 'A contributor assignment cannot end before it starts.' using errcode = '23514';
    end if;
  end loop;

  if old.status <> 'active' then
    return new;
  end if;

  used := exists (
    select 1 from public.training_sessions s
    where s.program_id = old.id
      and s.status in ('scheduled', 'completed')
      and s.program_link_origin in ('program_selection', 'catalog_mapping'));
  if not used then
    return new;
  end if;

  -- v5.05 Setup Mode: anyone allowed to edit programs (RLS) skips the version / minor-revision checks.
  paused := public.lp_versioning_paused();

  if not paused then
    select coalesce(sum((x->>'duration')::numeric), 0) into old_total from jsonb_array_elements(coalesce(old.agenda, '[]'::jsonb)) x;
    select coalesce(sum((x->>'duration')::numeric), 0) into new_total from jsonb_array_elements(coalesce(new.agenda, '[]'::jsonb)) x;

    -- structure: always a new version
    if row(new.delivery_type, new.delivery_parts, new.l3_required, new.allowed_modalities)
         is distinct from row(old.delivery_type, old.delivery_parts, old.l3_required, old.allowed_modalities) then
      raise exception 'This change needs a new program version (delivery type, delivery parts or modalities changed).' using errcode = '23514';
    end if;

    -- everything else follows Settings > Lists > Revision Rules
    select string_agg(label, ', ' order by label) into blocked
      from public.lp_design_changes(old.agenda, old.assessments, old.evaluation_config, new.agenda, new.assessments, new.evaluation_config) c
     where not public.lp_rule_is_minor(c.rule_key);
    if blocked is not null then
      raise exception 'This change needs a new program version (%).', blocked using errcode = '23514';
    end if;

    if (new.duration_minutes is distinct from old.duration_minutes or new_total <> old_total)
       and new.duration_minutes is distinct from new_total then
      raise exception 'The program duration must match the total of its agenda topics.' using errcode = '23514';
    end if;

    if (new.title is distinct from old.title or new.agenda is distinct from old.agenda
        or public.lp_without_ids(new.assessments) is distinct from public.lp_without_ids(old.assessments)
        or public.lp_without_ids(new.evaluation_config) is distinct from public.lp_without_ids(old.evaluation_config))
       and new.revision = old.revision then
      raise exception 'Title, agenda or evaluation changes on a program with implementations must be saved as a logged minor revision.' using errcode = '23514';
    end if;
  end if;

  for e in select x from jsonb_array_elements(coalesce(old.contributors, '[]'::jsonb)) x loop
    continue when not (e ? 'id');
    m := null;
    select x into m from jsonb_array_elements(coalesce(new.contributors, '[]'::jsonb)) x where x->>'id' = e->>'id' limit 1;
    if m is null then
      if nullif(e->>'addedAt', '') is null
         or ((e->>'addedAt')::timestamptz at time zone 'Asia/Manila')::date <> today then
        raise exception 'Contributor assignments cannot be deleted once the program has implementations. End the assignment instead.' using errcode = '23514';
      end if;
    else
      if m->>'profileId' is distinct from e->>'profileId' or m->>'role' is distinct from e->>'role' then
        raise exception 'A contributor assignment''s person and role cannot be changed. End it and add a new assignment.' using errcode = '23514';
      end if;
      if (m->>'startDate' is distinct from e->>'startDate'
          or (nullif(e->>'endDate', '') is not null and m->>'endDate' is distinct from e->>'endDate'))
         and not public.is_admin() then
        raise exception 'Only administrators can correct contributor assignment dates.' using errcode = '23514';
      end if;
    end if;
  end loop;

  return new;
end $$;

commit;
