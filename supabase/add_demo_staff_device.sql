-- SQL Editor / project admin only. Add ONE personally verified teammate device.
-- Replace STAFF_DEVICE_UUID with the code shown on their clinician web screen.
-- Links synthetic A and, when seeded, B~H. Preserves all existing devices, patient identity, care data and versions.
begin;

do $demo$
declare
  staff_device uuid := 'STAFF_DEVICE_UUID';
  demo_case uuid := '10000000-0000-0000-0000-000000000001';
begin
  if not exists(select 1 from auth.users where id=staff_device and is_anonymous
    and raw_user_meta_data->>'demo_channel'='staff') then
    raise exception 'Verify the teammate clinician device' using errcode='42501';
  end if;
  if not exists(select 1 from public.care_cases where id=demo_case) then
    raise exception 'Initialize synthetic case A first' using errcode='55000';
  end if;
  if exists(select 1 from public.profiles where id=staff_device
    and (role<>'doctor' or not demo_staff)) then
    raise exception 'Do not replace an existing non-demo profile' using errcode='42501';
  end if;
  insert into public.profiles(id,display_name,role,demo_staff)
    values(staff_device,'가상의료진','doctor',true)
    on conflict(id) do update set active=true
      where public.profiles.role='doctor' and public.profiles.demo_staff;
  insert into public.care_assignments(case_id,staff_id)
    values(demo_case,staff_device)
    on conflict(case_id,staff_id) do update set active=true;
  -- Also link synthetic room-display patients B~H (seed_room_display.sql) when present,
  -- so a newly approved clinician sees the same eight virtual patients as earlier devices.
  insert into public.care_assignments(case_id,staff_id)
    select c.id,staff_device from public.care_cases c
    where c.id between '10000000-0000-0000-0000-000000000002'
                   and '10000000-0000-0000-0000-000000000008'
      and c.display_name like '가상환자 %'
    on conflict(case_id,staff_id) do update set active=true;
end $demo$;

commit;
