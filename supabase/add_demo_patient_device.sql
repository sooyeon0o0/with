-- Project admin / SQL Editor only. Verify this exact code with its owner.
-- Adds a patient emulator to synthetic A without replacing its primary patient.
begin;
do $demo$
declare
  patient_device uuid := 'PATIENT_DEVICE_UUID';
  demo_case uuid := '10000000-0000-0000-0000-000000000001';
begin
  if not exists(select 1 from auth.users where id=patient_device and is_anonymous
    and raw_user_meta_data->>'demo_channel'='patient') then
    raise exception 'Verify the patient demo device' using errcode='42501';
  end if;
  if not exists(select 1 from public.care_cases where id=demo_case) then
    raise exception 'Initialize synthetic case A first' using errcode='55000';
  end if;
  if exists(select 1 from public.profiles where id=patient_device and (role<>'patient' or demo_staff))
    or exists(select 1 from public.care_cases where patient_id=patient_device and id<>demo_case) then
    raise exception 'Do not replace another patient or non-patient profile' using errcode='42501';
  end if;
  insert into public.profiles(id,display_name,role,demo_staff)
    values(patient_device,'가상환자 A','patient',false)
    on conflict(id) do update set active=true
      where public.profiles.role='patient' and not public.profiles.demo_staff;
  insert into public.demo_patient_devices(device_id,case_id) values(patient_device,demo_case)
    on conflict(device_id) do update set active=true;
end $demo$;
commit;
