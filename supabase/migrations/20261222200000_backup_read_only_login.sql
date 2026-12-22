-- What: a login named leap_backup that can read LEAP records and change nothing.
-- Why:  daily backup from the owner's computer to her private OneDrive folder.
-- Date + approval: 22 Dec 2026, approved by Sandra ("ok and do it on a weekday").
-- Password: none is set here, so nobody can sign in with it yet. The owner sets it herself.
--           Never put the password in this repository.
-- Not included on purpose: auth (sign-in passwords), vault, storage.
-- Rollback: 20261222200000_backup_read_only_login_ROLLBACK.sql
begin;
create role leap_backup with login noinherit nosuperuser nocreatedb nocreaterole noreplication bypassrls connection limit 3 password null;
comment on role leap_backup is 'Read-only login for the daily LEAP backup. Approved by Sandra, 22 Dec 2026.';
alter role leap_backup set default_transaction_read_only = on;
alter role leap_backup set statement_timeout = '10min';
grant usage on schema public, private to leap_backup;
grant select on all tables in schema public to leap_backup;
grant select on all tables in schema private to leap_backup;
grant select on all sequences in schema public to leap_backup;
grant select on all sequences in schema private to leap_backup;
-- tables added later are included without another change
alter default privileges for role postgres in schema public grant select on tables to leap_backup;
alter default privileges for role postgres in schema private grant select on tables to leap_backup;
alter default privileges for role postgres in schema public grant select on sequences to leap_backup;
alter default privileges for role postgres in schema private grant select on sequences to leap_backup;
commit;
