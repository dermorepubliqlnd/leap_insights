-- Undo 20261228080000: an L3 rating can again only be completed on or after its due date. Ratings already saved stay.
begin;
set local lock_timeout = '5s';
do $m$
declare d text := pg_get_functiondef('public.session_activity_progress_guard()'::regprocedure);
  z text := 'new.updated_at := now(); new.updated_by := auth.uid();'; p int := strpos(d,z);
begin
  if p = 0 or strpos(d,'L3 can be completed on or after its due date') > 0 then raise exception 'STOPPED, nothing changed.'; end if;
  execute left(d,p-1) || $c$if new.activity_key like 'l3:%' and new.state = 'done' then
    select x->>'dueDate' into due from jsonb_path_query(s.l3,'$[*]') x where new.activity_key = 'l3:' || (x->>'seriesId') limit 1;
    if due ~ '^\d{4}-\d{2}-\d{2}$' and due::date > (now() at time zone 'Asia/Manila')::date then
      raise exception 'L3 can be completed on or after its due date. Save the evidence for now.' using errcode = '23514';
    end if;
  end if;
  $c$ || substr(d,p);
end $m$;
commit;
