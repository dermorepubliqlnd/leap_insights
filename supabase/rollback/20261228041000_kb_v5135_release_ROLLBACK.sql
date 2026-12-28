-- Undo 20261228041000: puts back the wording each of the six articles had before the release.
begin;
update public.kb_entries e set title=v.title, content=v.content
  from (select distinct on (x.entry_id) x.entry_id, x.title, x.content from public.kb_entry_versions x join public.kb_entries k on k.id=x.entry_id
         where k.slug in ('learning-programs','self-led-programs','training-calendar','training-reports','settings-targets','whats-new-december-2026') and x.edited_at >= '2026-12-28 00:00+08' order by x.entry_id, x.edited_at) v
 where v.entry_id=e.id;
commit;
