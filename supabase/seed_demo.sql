-- Dedicated synthetic demo project only. First create these users in Auth > Users.
-- Choose strong passwords in the dashboard; no credentials belong in this file.
begin;
do $$ begin
  if (select count(*) from auth.users where email in
    ('patient-a@example.test','patient-b@example.test','nurse@example.test','doctor@example.test','outsider@example.test')) <> 5
  then raise exception 'Create all five Auth demo users first'; end if;
end $$;
insert into public.profiles(id,display_name,role)
select id, case email when 'patient-a@example.test' then '가상환자 A'
  when 'patient-b@example.test' then '가상환자 B' when 'nurse@example.test' then '가상간호사'
  when 'doctor@example.test' then '가상의사' else '담당 외 가상의사' end,
  case when email like 'patient-%' then 'patient' when email='nurse@example.test' then 'nurse' else 'doctor' end
from auth.users where email in ('patient-a@example.test','patient-b@example.test','nurse@example.test','doctor@example.test','outsider@example.test')
on conflict(id) do nothing;
insert into public.care_cases(id,patient_id,display_name,scheduled_at,expected_min,expected_max)
select '10000000-0000-0000-0000-000000000001'::uuid,id,'가상환자 A',now()+interval '1 hour',now()+interval '1 hour',now()+interval '90 minutes'
from auth.users where email='patient-a@example.test'
union all
select '10000000-0000-0000-0000-000000000002'::uuid,id,'가상환자 B',now()+interval '2 hours',now()+interval '2 hours',now()+interval '150 minutes'
from auth.users where email='patient-b@example.test'
on conflict(id) do nothing;
insert into public.care_assignments(case_id,staff_id)
select '10000000-0000-0000-0000-000000000001',id from auth.users where email in ('nurse@example.test','doctor@example.test')
on conflict do nothing;
insert into public.staff_notes(case_id,internal_note) values
('10000000-0000-0000-0000-000000000001','의료진 전용 가상 기록 — 환자 공개 데이터와 별도 보관') on conflict do nothing;
commit;
