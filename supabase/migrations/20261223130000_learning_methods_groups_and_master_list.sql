-- 20261223130000_learning_methods_groups_and_master_list
-- What:  Groups Learning Methods into learning and evaluation methods, and sets the owner's master list of
--        14: names, phases, level and learning time. Practice Activity becomes Practical Exercise,
--        Self-Paced Learning becomes Independent Study, On-the-Job Practice / Coaching becomes On-the-Job
--        Application, and the inactive Coaching / Mentoring comes back as Coaching.
-- Why:   Sandra, 23 Dec 2026 (master list and phase table).
-- Safe:  Programs refer to methods by id, so a rename changes only the name shown. On-the-Job Practice /
--        Coaching was on no program. An activity keeps a method whose phases change. Names, phases and
--        levels are shared with Live.
-- Applied status: docs/STATUS.md. Rollback: 20261223130000_learning_methods_groups_and_master_list_ROLLBACK.sql
begin;
set local lock_timeout = '5s';
alter table public.learning_methods add column if not exists method_group text;
alter table public.learning_methods drop constraint if exists learning_methods_group_chk;
alter table public.learning_methods add constraint learning_methods_group_chk check (method_group is null or method_group in ('learning','evaluation'));
-- the settings before this change, for the rollback
create table if not exists private.learning_methods_before_20261223 as select * from public.learning_methods;
alter table private.learning_methods_before_20261223 enable row level security;

do $$
declare n int; b text[] := array['pre','during','post'];
begin
  update public.learning_methods m
     set name = c.name, method_group = c.grp, applicable_phases = c.ilt, self_led_phases = coalesce(c.slt, m.self_led_phases),
         available_for = case when c.slt is null then array['ilt'] else array['ilt','slt'] end,
         suggested_level = c.lvl, counts_as_learning_time = c.time, is_active = true
    from (values
      ('Presentation / Demonstration','Presentation / Demonstration','learning',array['during'],array['during'],null::text,true),
      ('Facilitated Discussion','Facilitated Discussion','learning',array['during'],null::text[],null,true),
      ('Case Study','Case Study','learning',b,b,null,true),
      ('Practice Activity','Practical Exercise','learning',b,b,null,true),
      ('Self-Paced Learning','Independent Study','learning',b,b,null,true),
      ('On-the-Job Practice / Coaching','On-the-Job Application','learning',array['pre','post'],array['pre','post'],null,true),
      ('Coaching / Mentoring','Coaching','learning',b,array['pre','post'],null,true),
      ('Reflection / Action Planning','Reflection / Action Planning','learning',b,b,null,true),
      ('Survey','Survey','evaluation',b,b,null,true),
      ('Training Feedback','Training Feedback','evaluation',array['during','post'],array['during','post'],'l1',true),
      ('Knowledge Assessment','Knowledge Assessment','evaluation',b,b,'l2',true),
      ('Skills Assessment','Skills Assessment','evaluation',b,b,'l2',true),
      ('Workplace Behavior Evaluation','Workplace Behavior Evaluation','evaluation',array['pre','post'],array['pre','post'],'l3',false),
      ('Business Results Measurement','Business Results Measurement','evaluation',array['pre','post'],array['pre','post'],'l4',false)
    ) as c(was,name,grp,ilt,slt,lvl,time) where lower(btrim(m.name)) = lower(c.was);
  get diagnostics n = row_count;
  if n <> 14 then raise exception 'STOPPED, nothing changed: expected 14 methods, found %.', n; end if;
end $$;
comment on column public.learning_methods.method_group is 'learning or evaluation: the heading a method sits under. Null = follows its level.';
commit;
