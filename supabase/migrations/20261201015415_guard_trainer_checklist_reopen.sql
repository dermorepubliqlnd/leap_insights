-- Limit reopening a logged checklist completion to an administrator or the logger's supervisor.
begin;

create or replace function trainer_checklist_private.change_checklist_item_as_authorized(
  p_row text, p_index integer, p_task text, p_action text, p_reason text, p_phase text, p_days integer
)
returns public.session_checklists
language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := auth.uid();
  s public.training_sessions;
  item jsonb;
  completed_by uuid;
begin
  if actor is null then
    raise exception 'Authentication is required.' using errcode = '42501';
  end if;

  if p_action in ('undo','na') then
    select * into s from public.training_sessions
      where id = (select session_id from public.session_checklists where id = p_row) for update;
    if not found or not coalesce(public.can_edit_training_session(s.trainer_id,s.co_facilitator_id,s.created_by),false) then
      raise exception 'You cannot update this session checklist.' using errcode = '42501';
    end if;

    select items->p_index into item from public.session_checklists
      where id = p_row and session_id = s.id for update;
    if item->>'completedOn' is not null then
      if p_action = 'na' then
        raise exception 'Reopen this completed item before requesting N/A.';
      end if;
      select nullif(event->>'actorId','')::uuid into completed_by
        from jsonb_array_elements(coalesce(item->'completionEvents','[]')) with ordinality history(event,n)
        where event->>'action' = 'done' order by n desc limit 1;
      completed_by := coalesce(completed_by,s.trainer_id,s.co_facilitator_id,s.created_by);
      if not (coalesce(public.is_admin(),false) or coalesce(public.is_in_my_downline(completed_by),false)) then
        raise exception 'Only an administrator or the person''s supervisor can reopen this completion.' using errcode = '42501';
      end if;
    end if;
  end if;

  return trainer_checklist_private.change_trainer_checklist_item(
    p_row,p_index,p_task,p_action,p_reason,p_phase,p_days);
end $$;

revoke all on function trainer_checklist_private.change_checklist_item_as_authorized(text,integer,text,text,text,text,integer)
  from public, anon;
grant execute on function trainer_checklist_private.change_checklist_item_as_authorized(text,integer,text,text,text,text,integer)
  to authenticated;
revoke execute on function trainer_checklist_private.change_trainer_checklist_item(text,integer,text,text,text,text,integer)
  from authenticated;

create or replace function public.change_trainer_checklist_item(
  p_row text, p_index integer, p_task text, p_action text, p_reason text default null,
  p_phase text default null, p_days integer default null
)
returns public.session_checklists language sql security invoker set search_path = '' as $$
  select trainer_checklist_private.change_checklist_item_as_authorized(p_row,p_index,p_task,p_action,p_reason,p_phase,p_days)
$$;

commit;
