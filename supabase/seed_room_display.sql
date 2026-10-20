-- Admin SQL Editor only, after 202610200001_room_display.sql.
-- Synthetic screenshot fixture. Existing case A identity/devices are preserved.
-- A recovery = completed surgery; B/F surgery; C/E/G waiting; D/H recovery.
-- Required timestamps for B-H copy A's demo baseline, NOT clinical predictions.
-- No real login is issued for B-H: banned auth placeholders, inactive profiles.
begin;
lock table public.care_cases in share row exclusive mode;
do $$ begin
  if not exists(select 1 from public.care_cases
    where id='10000000-0000-0000-0000-000000000001' and display_name='가상환자 A') then
    raise exception 'Existing synthetic case A required';
  end if;
  if exists(select 1 from auth.users where id between
    '72000000-0000-0000-0000-000000000002'::uuid and
    '72000000-0000-0000-0000-000000000008'::uuid
    and coalesce(raw_app_meta_data->>'fixture','') <> 'gyeot-room-display') then
    raise exception 'Fixture identity collision';
  end if;
  if exists(select 1 from public.care_cases where id between
    '10000000-0000-0000-0000-000000000002'::uuid and
    '10000000-0000-0000-0000-000000000008'::uuid
    and patient_id::text not like '72000000-0000-0000-0000-%') then
    raise exception 'Existing case collision; no overwrite';
  end if;
end $$;
create temporary table original_a on commit drop as
select patient_id,scheduled_at,expected_min,expected_max,patient_message,guidance
from public.care_cases where id='10000000-0000-0000-0000-000000000001';
create temporary table room_fixture on commit drop as
select n, ('10000000-0000-0000-0000-'||lpad(n::text,12,'0'))::uuid as id,
  ('72000000-0000-0000-0000-'||lpad(n::text,12,'0'))::uuid as patient_id,
  '가상환자 '||letter as display_name, room_number, room_order, sex, age,
  department_code, '가상의사 '||doctor as surgeon_name, stage
from (values
  (1,'A',1,1,'F',45,'D1','A','recovery'),
  (2,'B',1,2,'M',60,'D1','A','surgery'),
  (3,'C',2,1,'F',33,'D2','B','waiting'),
  (4,'D',5,1,'M',52,'D2','B','recovery'),
  (5,'E',5,2,'F',41,'D1','A','waiting'),
  (6,'F',6,1,'M',37,'D3','C','surgery'),
  (7,'G',8,1,'F',58,'D2','B','waiting'),
  (8,'H',9,1,'M',48,'D1','A','recovery')
) v(n,letter,room_number,room_order,sex,age,department_code,doctor,stage);

insert into public.operating_rooms(number,is_open,is_cleaning)
select n, n not in (3,7,11), n in (2,10) from generate_series(1,12) n
on conflict(number) do update set is_open=excluded.is_open,is_cleaning=excluded.is_cleaning;

insert into auth.users(id,email,banned_until,raw_app_meta_data,raw_user_meta_data)
select patient_id,'gyeot-room-'||lower(right(display_name,1))||'@example.test',
  'infinity'::timestamptz,'{"fixture":"gyeot-room-display"}'::jsonb,'{}'::jsonb
from room_fixture where n>1 on conflict(id) do nothing;
insert into public.profiles(id,display_name,role,active)
select patient_id,display_name,'patient',false from room_fixture where n>1
on conflict(id) do nothing;

insert into public.care_cases(id,patient_id,display_name,stage,scheduled_at,
  expected_min,expected_max,patient_message,room_number,room_order,sex,age,department_code,surgeon_name)
select f.id,f.patient_id,f.display_name,f.stage,a.scheduled_at,a.expected_min,a.expected_max,
  '화면 구성용 가상 자료입니다. 실제 의료 일정이 아닙니다.',
  f.room_number,f.room_order,f.sex,f.age,f.department_code,f.surgeon_name
from room_fixture f cross join public.care_cases a
where f.n>1 and a.id='10000000-0000-0000-0000-000000000001'
on conflict(id) do nothing;

-- Preserve A's patient_id, time ranges, public messages and device assignments.
update public.care_cases c set stage=f.stage,room_number=f.room_number,
  room_order=f.room_order,sex=f.sex,age=f.age,department_code=f.department_code,
  surgeon_name=f.surgeon_name,version=c.version+1,updated_at=now()
from room_fixture f where c.id=f.id and
  (c.stage,c.room_number,c.room_order,c.sex,c.age,c.department_code,c.surgeon_name)
  is distinct from (f.stage,f.room_number,f.room_order,f.sex,f.age,f.department_code,f.surgeon_name);

-- Only already-approved active demo clinicians assigned to A receive B-H.
insert into public.care_assignments(case_id,staff_id,active)
select f.id,p.id,true from room_fixture f
join public.care_assignments a on a.case_id='10000000-0000-0000-0000-000000000001' and a.active
join public.profiles p on p.id=a.staff_id and p.active and p.demo_staff and p.role='doctor'
where f.n>1 on conflict(case_id,staff_id) do nothing;

do $$ begin
  if (select count(*) from public.care_cases c join room_fixture f on c.id=f.id) <> 8 then
    raise exception 'Expected all eight synthetic cases';
  end if;
  if (select to_jsonb(a) from original_a a) is distinct from
    (select jsonb_build_object('patient_id',patient_id,'scheduled_at',scheduled_at,
      'expected_min',expected_min,'expected_max',expected_max,'patient_message',patient_message,
      'guidance',guidance) from public.care_cases where id='10000000-0000-0000-0000-000000000001') then
    raise exception 'A identity or guidance changed';
  end if;
end $$;
commit;
select display_name,room_number,room_order,sex,age,department_code,surgeon_name,stage
from public.care_cases where id in
  (select ('10000000-0000-0000-0000-'||lpad(n::text,12,'0'))::uuid from generate_series(1,8)n)
order by display_name;
