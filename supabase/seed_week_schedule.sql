-- Admin SQL Editor only, after seed_room_display.sql.
-- Synthetic demo fixture: spread virtual patients B~H across the CURRENT week
-- (Sun~Sat, Asia/Seoul) so the clinician web "수술 일정" calendar has entries.
-- Times are fixed demo examples, NOT clinical predictions. Case A and its
-- patient device are untouched. Re-run any week to move B~H into that week.
begin;
do $$ begin
  if (select count(*) from public.care_cases where id between
    '10000000-0000-0000-0000-000000000002'::uuid and
    '10000000-0000-0000-0000-000000000008'::uuid
    and display_name like '가상환자 %') <> 7 then
    raise exception 'Synthetic cases B~H (seed_room_display.sql) required';
  end if;
end $$;
with week as (
  select (now() at time zone 'Asia/Seoul')::date
    - extract(dow from (now() at time zone 'Asia/Seoul'))::int as sunday
), plan(n, day_offset, entry, stage) as (values
  -- completed earlier in the week, in surgery today, scheduled (preparing) later
  (2, 1, time '09:00', 'recovery'),   -- B  Mon
  (4, 2, time '10:30', 'recovery'),   -- D  Tue
  (8, 3, time '08:30', 'recovery'),   -- H  Wed
  (6, 3, time '13:00', 'surgery'),    -- F  Wed
  (3, 4, time '09:00', 'preparing'),  -- C  Thu
  (7, 4, time '14:00', 'preparing'),  -- G  Thu
  (5, 5, time '10:00', 'preparing')   -- E  Fri
), slot as (
  select ('10000000-0000-0000-0000-'||lpad(n::text,12,'0'))::uuid as id, stage,
    ((w.sunday + day_offset) + entry) at time zone 'Asia/Seoul' as entry_at
  from plan, week w
)
update public.care_cases c set
  stage = s.stage,
  scheduled_at = s.entry_at,
  expected_min = s.entry_at,
  expected_max = s.entry_at + interval '30 minutes',
  surgery_min = s.entry_at + interval '2 hours',
  surgery_max = s.entry_at + interval '3 hours',
  version = c.version + 1,
  updated_at = now()
from slot s
where c.id = s.id and c.display_name like '가상환자 %';
commit;

select display_name, stage,
  to_char(expected_min at time zone 'Asia/Seoul','MM/DD Dy HH24:MI') as entry_kst
from public.care_cases
where id between '10000000-0000-0000-0000-000000000001'::uuid
  and '10000000-0000-0000-0000-000000000008'::uuid
order by expected_min;
