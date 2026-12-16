-- Run in a dedicated Supabase demo project's SQL Editor after the migration.
-- Fixtures and all mutations are rolled back. No pgTAP or Docker required.
begin;
create function pg_temp.expect_count(q text, n integer) returns void language plpgsql as $$
declare actual bigint;
begin execute q into actual;
  if actual <> n then raise exception 'expected %, got %: %',n,actual,q; end if;
end $$;
create function pg_temp.expect_error(q text, expected text) returns void language plpgsql as $$
begin
  begin execute q;
  exception when others then
    if sqlstate = expected then return; end if;
    raise;
  end;
  raise exception 'expected SQLSTATE %, but query succeeded: %',expected,q;
end $$;
insert into auth.users(id,email) values
('20000000-0000-0000-0000-000000000001','security-a@example.test'),
('20000000-0000-0000-0000-000000000002','security-b@example.test'),
('20000000-0000-0000-0000-000000000003','security-nurse@example.test'),
('20000000-0000-0000-0000-000000000004','security-doctor@example.test'),
('20000000-0000-0000-0000-000000000005','security-outsider@example.test'),
('20000000-0000-0000-0000-000000000006','security-guardian@example.test');
insert into public.profiles(id,display_name,role) values
('20000000-0000-0000-0000-000000000001','가상 A','patient'),
('20000000-0000-0000-0000-000000000002','가상 B','patient'),
('20000000-0000-0000-0000-000000000003','가상 간호사','nurse'),
('20000000-0000-0000-0000-000000000004','가상 의사','doctor'),
('20000000-0000-0000-0000-000000000005','담당 외','doctor'),
('20000000-0000-0000-0000-000000000006','보호자','guardian');
insert into public.care_cases(id,patient_id,display_name,scheduled_at,expected_min,expected_max) values
('30000000-0000-0000-0000-000000000001','20000000-0000-0000-0000-000000000001','가상 A',now(),now(),now()+interval '30 min'),
('30000000-0000-0000-0000-000000000002','20000000-0000-0000-0000-000000000002','가상 B',now(),now(),now()+interval '30 min');
insert into public.care_assignments(case_id,staff_id) values
('30000000-0000-0000-0000-000000000001','20000000-0000-0000-0000-000000000003'),
('30000000-0000-0000-0000-000000000001','20000000-0000-0000-0000-000000000004');
insert into public.staff_notes values('30000000-0000-0000-0000-000000000001','내부 전용',now());
set local role anon;
select pg_temp.expect_error('select * from public.care_cases','42501');
select pg_temp.expect_error('select public.acknowledge_care(null,1)','42501');
set local role authenticated;
select set_config('request.jwt.claim.sub','20000000-0000-0000-0000-000000000001',true);
select pg_temp.expect_count($q$select count(*) from public.care_cases where id::text like '30000000-%'$q$,1);
select pg_temp.expect_count('select count(*) from public.staff_notes',0);
select pg_temp.expect_error($q$update public.profiles set role='doctor'$q$,'42501');
select pg_temp.expect_error($q$update public.care_cases set stage='surgery'$q$,'42501');
select pg_temp.expect_error($q$delete from public.care_cases$q$,'42501');
select pg_temp.expect_error($q$insert into public.care_assignments select * from public.care_assignments$q$,'42501');
select public.acknowledge_care('30000000-0000-0000-0000-000000000001',1);
select pg_temp.expect_count($q$select count(*) from public.patient_receipts where acknowledged_version=1$q$,1);
select pg_temp.expect_error($q$select public.acknowledge_care('30000000-0000-0000-0000-000000000002',1)$q$,'42501');
select pg_temp.expect_error($q$select public.acknowledge_care('30000000-0000-0000-0000-000000000001',null)$q$,'40001');
select set_config('request.jwt.claim.sub','20000000-0000-0000-0000-000000000005',true);
select pg_temp.expect_count('select count(*) from public.care_cases',0);
select pg_temp.expect_error($q$select public.update_care_case('30000000-0000-0000-0000-000000000001',1,'waiting',now(),now(),'x')$q$,'42501');
select set_config('request.jwt.claim.sub','20000000-0000-0000-0000-000000000006',true);
select pg_temp.expect_count('select count(*) from public.care_cases',0);
select set_config('request.jwt.claim.sub','20000000-0000-0000-0000-000000000003',true);
select pg_temp.expect_count($q$select count(*) from public.care_cases where id::text like '30000000-%'$q$,1);
select pg_temp.expect_count($q$select count(*) from public.staff_notes where internal_note='내부 전용'$q$,1);
select pg_temp.expect_error($q$select public.update_care_case('30000000-0000-0000-0000-000000000001',1,'waiting',now(),now(),'new')$q$,'42501');
select public.update_care_case(id,version,'waiting',expected_min,expected_max,patient_message) from public.care_cases;
select pg_temp.expect_count($q$select count(*) from public.care_cases where stage='waiting' and version=2$q$,1);
select pg_temp.expect_error($q$select public.update_care_case(id,1,'waiting',expected_min,expected_max,patient_message) from public.care_cases$q$,'40001');
select pg_temp.expect_error($q$select public.update_care_case(id,version,'surgery',expected_min,expected_max,patient_message) from public.care_cases$q$,'22023');
select public.update_care_case(id,version,'waiting',expected_min,expected_max,patient_message) from public.care_cases;
select public.update_care_case(id,version,'entered',expected_min,expected_max,patient_message) from public.care_cases;
select pg_temp.expect_error($q$select public.update_care_case(id,version,'anesthesia',expected_min,expected_max,patient_message) from public.care_cases$q$,'42501');
select set_config('request.jwt.claim.sub','20000000-0000-0000-0000-000000000004',true);
select pg_temp.expect_error($q$select public.update_care_case(id,version,stage,expected_max+interval '1 min',expected_min,patient_message) from public.care_cases$q$,'22023');
select public.update_care_case(id,version,'anesthesia',expected_min+interval '10 min',expected_max+interval '10 min','승인된 가상 안내') from public.care_cases;
select public.update_care_case(id,version,'surgery',expected_min,expected_max,patient_message) from public.care_cases;
select pg_temp.expect_count($q$select count(*) from public.care_cases where stage='surgery' and patient_message='승인된 가상 안내'$q$,1);
select public.update_care_case(id,version,'recovery',expected_min,expected_max,patient_message) from public.care_cases;
select pg_temp.expect_error($q$select public.update_care_case(id,version,'ward',expected_min,expected_max,patient_message) from public.care_cases$q$,'42501');
select set_config('request.jwt.claim.sub','20000000-0000-0000-0000-000000000003',true);
select pg_temp.expect_error($q$select public.update_care_case(id,version,'inpatient',expected_min,expected_max,patient_message) from public.care_cases$q$,'22023');
select public.update_care_case(id,version,'ward',expected_min,expected_max,patient_message) from public.care_cases;
select public.update_care_case(id,version,'inpatient',expected_min,expected_max,patient_message) from public.care_cases;
select pg_temp.expect_error($q$select public.update_care_case(id,version-1,'discharged',expected_min,expected_max,patient_message) from public.care_cases$q$,'40001');
select public.update_care_case(id,version,'discharged',expected_min,expected_max,patient_message) from public.care_cases;
select pg_temp.expect_count($q$select count(*) from public.care_cases where stage='discharged'$q$,1);
select pg_temp.expect_error($q$select public.update_care_case(id,version,'inpatient',expected_min,expected_max,patient_message) from public.care_cases$q$,'22023');
select pg_temp.expect_error('select * from public.audit_events','42501');
select set_config('request.jwt.claim.sub','20000000-0000-0000-0000-000000000004',true);
reset role;
update public.care_assignments set active=false where staff_id='20000000-0000-0000-0000-000000000004';
set local role authenticated;
select pg_temp.expect_count('select count(*) from public.care_cases',0);
select pg_temp.expect_error($q$select public.update_care_case('30000000-0000-0000-0000-000000000001',6,'recovery',now(),now(),'x')$q$,'42501');
reset role;
update public.profiles set active=false where id='20000000-0000-0000-0000-000000000001';
set local role authenticated;
select set_config('request.jwt.claim.sub','20000000-0000-0000-0000-000000000001',true);
select pg_temp.expect_count('select count(*) from public.care_cases',0);
reset role;
rollback;
