-- Rollback for 20261223150000_kb_refresh_december: puts back each article's previous wording and archives the two new ones.
begin;
update public.kb_entries e set title=v.title, content=v.content
  from (select distinct on (entry_id) entry_id, title, content from public.kb_entry_versions where edited_at::date = date '2026-12-23' order by entry_id, edited_at) v
 where v.entry_id=e.id;
update public.kb_entries set archived_at=now() where slug in ('self-led-programs','whats-new-december-2026');
update public.kb_entries set is_active=false where slug <> 'learning-methods';
commit;
