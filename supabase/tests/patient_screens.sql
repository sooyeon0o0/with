begin;
create function pg_temp.expect_count(q text,n integer) returns void language plpgsql as $$declare actual bigint;begin execute q into actual;if actual<>n then raise exception 'expected %, got %: %',n,actual,q;end if;end$$;
create function pg_temp.expect_error(q text,expected text) returns void language plpgsql as $$begin begin execute q;exception when others then if sqlstate=expected then return;end if;raise;end;raise exception 'expected %: %',expected,q;end$$;
insert into auth.users(id,email) values
('40000000-0000-0000-0000-000000000001','screens-patient@example.test'),
('40000000-0000-0000-0000-000000000002','screens-nurse@example.test'),
('40000000-0000-0000-0000-000000000003','screens-doctor@example.test'),
('40000000-0000-0000-0000-000000000004','screens-outsider@example.test');
insert into public.profiles(id,display_name,role) values
('40000000-0000-0000-0000-000000000001','가상 A','patient'),
('40000000-0000-0000-0000-000000000002','가상 간호사','nurse'),
('40000000-0000-0000-0000-000000000003','가상 의사','doctor'),
('40000000-0000-0000-0000-000000000004','담당 외','doctor');
insert into public.care_cases(id,patient_id,display_name,scheduled_at,expected_min,expected_max) values
('50000000-0000-0000-0000-000000000001','40000000-0000-0000-0000-000000000001','가상 A',now(),now(),now()+interval '30 min');
insert into public.care_assignments(case_id,staff_id) values
('50000000-0000-0000-0000-000000000001','40000000-0000-0000-0000-000000000002'),
('50000000-0000-0000-0000-000000000001','40000000-0000-0000-0000-000000000003');
set local role anon;
select pg_temp.expect_error('select * from public.patient_alerts','42501');
set local role authenticated;
select set_config('request.jwt.claim.sub','40000000-0000-0000-0000-000000000002',true);
select public.publish_patient_update('50000000-0000-0000-0000-000000000001',1,'guidance','{"fasting":"가상 금식 확인","medication":"가상 복약 확인"}');
select pg_temp.expect_count($q$select count(*) from public.patient_alerts where screen='guidance'$q$,1);
select pg_temp.expect_count($q$select count(*) from public.care_cases where guidance->>'fasting'='가상 금식 확인'$q$,1);
select pg_temp.expect_error($q$select public.publish_patient_update('50000000-0000-0000-0000-000000000001',1,'guidance','{"fasting":"x"}')$q$,'40001');
select pg_temp.expect_error($q$select public.publish_patient_update('50000000-0000-0000-0000-000000000001',2,'guidance','{"internal_note":"secret"}')$q$,'22023');
select pg_temp.expect_error($q$select public.publish_patient_update('50000000-0000-0000-0000-000000000001',2,'guidance','{"fasting":null}')$q$,'22023');
select pg_temp.expect_error($q$select public.publish_patient_update('50000000-0000-0000-0000-000000000001',2,'schedule','{}')$q$,'42501');
select pg_temp.expect_error('insert into public.patient_alerts(case_id,case_version,screen,title) values(gen_random_uuid(),1,''guidance'',''x'')','42501');
select set_config('request.jwt.claim.sub','40000000-0000-0000-0000-000000000003',true);
select public.publish_patient_update(id,version,'schedule',jsonb_build_object('surgery_min',now(),'surgery_max',now()+interval '30 min','rounds_min',now()+interval '1 hour','rounds_max',now()+interval '90 min','meeting','가상 면담 예정')) from public.care_cases;
select pg_temp.expect_count($q$select count(*) from public.patient_alerts where screen='patientAfterSchedule'$q$,1);
select public.update_care_case(id,version,stage,expected_min+interval '10 min',expected_max+interval '10 min','승인된 가상 지연 안내') from public.care_cases;
select pg_temp.expect_count($q$select count(*) from public.patient_alerts where screen='patientDelay'$q$,1);
select pg_temp.expect_error($q$select public.publish_patient_update(id,version,'schedule',jsonb_build_object('surgery_min',now()+interval '2 hours','surgery_max',now(),'rounds_min',now(),'rounds_max',now(),'meeting','x')) from public.care_cases$q$,'22023');
select set_config('request.jwt.claim.sub','40000000-0000-0000-0000-000000000001',true);
select pg_temp.expect_count('select count(*) from public.patient_alerts',3);
select pg_temp.expect_error($q$select public.publish_patient_update('50000000-0000-0000-0000-000000000001',4,'guidance','{"fasting":"x"}')$q$,'42501');
select set_config('request.jwt.claim.sub','40000000-0000-0000-0000-000000000004',true);
select pg_temp.expect_count('select count(*) from public.patient_alerts',0);
select pg_temp.expect_error($q$select public.publish_patient_update('50000000-0000-0000-0000-000000000001',4,'guidance','{"fasting":"x"}')$q$,'42501');
reset role;
rollback;
