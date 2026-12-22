-- 20261223120000_l2_pass_mark_follows_requirement
-- What:  An L2 assessment needs a passing score only when its Requirement is Score. Completion, Rating
--        and None save without one. A score that is given must still be 0 to 100.
-- Why:   Training Design has offered these requirements since v5.36, but this October rule still demanded a
--        pass mark on every post-test, so the save was refused (Sandra, 23 Dec 2026, self-led draft).
-- Safe:  Only relaxes the rule, so every saved program still passes. Shared database: Live and Preview.
-- Applied status: docs/STATUS.md. Rollback: 20261223120000_l2_pass_mark_follows_requirement_ROLLBACK.sql
begin;
set local lock_timeout = '5s';
create or replace function public.learning_program_l2_valid(config jsonb, items jsonb)
returns boolean language plpgsql immutable set search_path to 'public' as $function$
declare item jsonb; score text;
begin
  if coalesce(config #>> '{l2,enabled}','false') <> 'true' then return true; end if;
  if jsonb_typeof(items) is distinct from 'array' or jsonb_array_length(items)=0 then return false; end if;
  for item in select value from jsonb_array_elements(items) loop
    if nullif(btrim(item->>'name'),'') is null then return false; end if;
    if item->'pre' is distinct from 'true'::jsonb and item->'post' is distinct from 'true'::jsonb then return false; end if;
    if item->'post' = 'true'::jsonb
       and coalesce(btrim(item->>'type'),'') not in ('Confidence Self-Assessment','Commitment / Action Plan') then
      score := item->>'passingScore';
      if score is null then
        if item->>'completionCriteria' = 'score' then return false; end if;
      elsif score !~ '^[0-9]+(\.[0-9]+)?$' or score::numeric > 100 then return false; end if;
    end if;
  end loop;
  return true;
end $function$;
commit;
