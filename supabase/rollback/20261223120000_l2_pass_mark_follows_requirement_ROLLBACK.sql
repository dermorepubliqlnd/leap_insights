-- Rollback for 20261223120000_l2_pass_mark_follows_requirement: the 18 Oct rule, word for word.
-- Programs saved without a pass mark in the meantime cannot be edited until each one has a score.
begin;
create or replace function public.learning_program_l2_valid(config jsonb, items jsonb)
returns boolean language plpgsql immutable set search_path to 'public' as $function$
declare item jsonb; score text;
begin
  if coalesce(config #>> '{l2,enabled}','false') <> 'true' then return true; end if;
  if jsonb_typeof(items) <> 'array' or jsonb_array_length(items)=0 then return false; end if;
  for item in select value from jsonb_array_elements(items) loop
    if nullif(btrim(item->>'name'),'') is null then return false; end if;
    if item->'pre' is distinct from 'true'::jsonb and item->'post' is distinct from 'true'::jsonb then return false; end if;
    if item->'post' = 'true'::jsonb
       and coalesce(btrim(item->>'type'),'') not in ('Confidence Self-Assessment','Commitment / Action Plan') then
      score := item->>'passingScore';
      if score is null or score !~ '^[0-9]+(\.[0-9]+)?$' then return false; end if;
      if score::numeric < 0 or score::numeric > 100 then return false; end if;
    end if;
  end loop;
  return true;
end $function$;
commit;
