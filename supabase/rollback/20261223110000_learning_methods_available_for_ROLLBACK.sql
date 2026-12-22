-- Rollback for 20261223110000_learning_methods_available_for. Deactivates Case Study again, as it was before.
begin;
alter table public.learning_methods drop column if exists available_for, drop column if exists self_led_phases;
update public.learning_methods set is_active = false where lower(btrim(name)) = 'case study';
commit;
