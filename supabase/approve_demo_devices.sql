-- INITIAL SETUP / DEVICE REPLACEMENT ONLY: retires previous demo connections.
-- To add teammates without disconnecting existing devices, use
-- add_demo_staff_device.sql instead. No patient UUID is needed for staff addition.
-- SQL Editor / project admin only. Replace both UUID placeholders with the
-- IDs of the two devices you just launched, not a request from an unknown user.
-- Repeat only for a new identity (logout, cleared data, another browser/origin).
-- Android and web Cloud demo restarts restore encrypted session storage.
begin;
do $demo$
declare
  patient_device uuid := 'PATIENT_DEVICE_UUID';
  staff_device uuid := 'STAFF_DEVICE_UUID';
  demo_case uuid := '10000000-0000-0000-0000-000000000001';
begin
  if not exists(select 1 from auth.users where id=patient_device and is_anonymous
    and raw_user_meta_data->>'demo_channel'='patient') or
    not exists(select 1 from auth.users where id=staff_device and is_anonymous
    and raw_user_meta_data->>'demo_channel'='staff') then
    raise exception 'Verify the two currently running demo devices';
  end if;
  -- Retire previously approved synthetic sessions without deleting history.
  update public.profiles set active=false where id in
    (select staff_id from public.care_assignments where case_id=demo_case)
    and demo_staff and id<>staff_device;
  update public.profiles set active=false where id in
    (select patient_id from public.care_cases where id=demo_case)
    and id<>patient_device;
  update public.care_assignments set active=false where case_id=demo_case and staff_id<>staff_device;
  insert into public.profiles(id,display_name,role,demo_staff) values
    (patient_device,'가상환자 A','patient',false),
    (staff_device,'가상의료진','doctor',true)
    on conflict(id) do update set active=true,display_name=excluded.display_name,
      role=excluded.role,demo_staff=excluded.demo_staff;
  insert into public.care_cases(id,patient_id,display_name,scheduled_at,expected_min,expected_max,guidance)
    values(demo_case,patient_device,'가상환자 A',now()+interval '1 hour',
      now()+interval '1 hour',now()+interval '90 minutes',
      '{"fasting":"가상 금식 안내 확인 중","medication":"가상 복약 안내 확인 중 · 투여 전","rounds":"회진 시간 확인 중","meeting":"확정 일정 없음","infusion":"확인된 수액 안내 없음"}')
    on conflict(id) do update set patient_id=excluded.patient_id,
      version=public.care_cases.version+1,updated_at=now();
  insert into public.care_assignments(case_id,staff_id) values(demo_case,staff_device)
    on conflict(case_id,staff_id) do update set active=true;
  insert into public.staff_notes(case_id,internal_note) values(demo_case,'의료진 전용 가상 기록')
    on conflict(case_id) do nothing;
end $demo$;
commit;
