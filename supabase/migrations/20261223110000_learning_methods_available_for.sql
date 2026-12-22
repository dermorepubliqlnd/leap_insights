-- 20261223110000_learning_methods_available_for
-- What:  Learning Methods can be offered to instructor-led programs, self-led programs or both, with
--        separate phases for self-led. Adds available_for and self_led_phases, sets the owner's starting
--        split, and switches the existing (inactive) Case Study method back on.
-- Why:   Sandra, 23 Dec 2026: limit methods for self-led, adjustable in Settings.
-- Safe:  Adds two columns. No program, session or existing method setting is changed. A method already on
--        an activity stays there. Live ignores the new columns; Case Study becomes selectable on Live too.
-- Date:  2026-12-23. Applied status: docs/STATUS.md.
-- Rollback: 20261223110000_learning_methods_available_for_ROLLBACK.sql
begin;
set local lock_timeout = '5s';

alter table public.learning_methods
  add column if not exists available_for text[] not null default array['ilt','slt'],
  add column if not exists self_led_phases text[];
alter table public.learning_methods drop constraint if exists learning_methods_available_for_chk;
alter table public.learning_methods add constraint learning_methods_available_for_chk
  check (cardinality(available_for) >= 1 and available_for <@ array['ilt','slt']);
alter table public.learning_methods drop constraint if exists learning_methods_self_led_phases_chk;
alter table public.learning_methods add constraint learning_methods_self_led_phases_chk
  check (self_led_phases is null or (cardinality(self_led_phases) >= 1 and self_led_phases <@ array['pre','during','post']));

do $$
declare n int;
begin
  update public.learning_methods m set available_for = c.types, self_led_phases = c.phases
    from (values
      ('Self-Paced Learning',array['ilt','slt'],array['pre','during','post']),
      ('Knowledge Assessment',array['ilt','slt'],array['pre','during','post']),
      ('Survey',array['ilt','slt'],array['pre','during','post']),
      ('Practice Activity',array['ilt','slt'],array['during','post']),
      ('Case Study',array['ilt','slt'],array['during','post']),
      ('Reflection / Action Planning',array['ilt','slt'],array['during','post']),
      ('Training Feedback',array['ilt','slt'],array['during','post']),
      ('Skills Assessment',array['ilt','slt'],array['post']),
      ('On-the-Job Practice / Coaching',array['ilt','slt'],array['post']),
      ('Workplace Behavior Evaluation',array['ilt','slt'],array['post']),
      ('Business Results Measurement',array['ilt','slt'],array['post']),
      ('Facilitated Discussion',array['ilt'],null),
      ('Presentation / Demonstration',array['ilt'],null)
    ) as c(name,types,phases) where lower(btrim(m.name)) = lower(c.name);
  get diagnostics n = row_count;
  if n <> 13 then raise exception 'STOPPED, nothing changed: expected 13 methods, found %.', n; end if;
end $$;
update public.learning_methods set is_active = true where lower(btrim(name)) = 'case study' and not is_active;

comment on column public.learning_methods.available_for is 'Delivery types offered this method in Training Design: ilt, slt.';
comment on column public.learning_methods.self_led_phases is 'Self-led phases this method may be chosen in: pre, during, post. Null = same as applicable_phases.';
commit;
