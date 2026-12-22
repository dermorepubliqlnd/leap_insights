-- Rollback for 20261223130000_learning_methods_groups_and_master_list. Puts back each method as it was.
begin;
update public.learning_methods m set name=b.name, is_active=b.is_active, suggested_level=b.suggested_level, counts_as_learning_time=b.counts_as_learning_time,
  applicable_phases=b.applicable_phases, available_for=b.available_for, self_led_phases=b.self_led_phases
  from private.learning_methods_before_20261223 b where b.id=m.id;
alter table public.learning_methods drop column if exists method_group;
drop table private.learning_methods_before_20261223;
commit;
