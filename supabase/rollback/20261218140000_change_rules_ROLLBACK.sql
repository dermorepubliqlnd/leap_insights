-- Rollback for 20261218140000_change_rules.sql
--
-- Drops public.change_rules entirely. Safe: the frontend falls back to its built-in classification
-- for every key the table does not carry, so removing the table restores the behaviour that shipped
-- in v5.51. Any classification an admin changed in Settings is lost with it -- copy the table first
-- if those choices matter:
--   create table public.change_rules_backup as select * from public.change_rules;

begin;
drop policy if exists change_rules_read  on public.change_rules;
drop policy if exists change_rules_write on public.change_rules;
drop table if exists public.change_rules;
commit;
