begin;
create function pg_temp.expect_error(q text, expected text) returns void language plpgsql as $$
begin begin execute q; exception when others then if sqlstate=expected then return; end if; raise; end; raise exception 'expected error %',expected; end $$;
create function pg_temp.expect_count(q text,n bigint) returns void language plpgsql as $$
declare actual bigint; begin execute q into actual; if actual<>n then raise exception 'expected %, got %',n,actual;end if;end $$;
insert into auth.users(id,email) values
('70000000-0000-0000-0000-000000000001','reset-patient@example.test'),
('70000000-0000-0000-0000-000000000002','reset-clinician@example.test');
insert into public.profiles(id,display_name,role) values
('70000000-0000-0000-0000-000000000001','가상 환자','patient'),
('70000000-0000-0000-0000-000000000002','가상 의료진','doctor');
insert into public.care_cases(id,patient_id,display_name,scheduled_at,expected_min,expected_max) values
('10000000-0000-0000-0000-000000000001','70000000-0000-0000-0000-000000000001','가상 A',now(),now(),now()),
('70000000-0000-0000-0000-000000000003','70000000-0000-0000-0000-000000000001','가상 B',now(),now(),now())
on conflict(id) do update set patient_id=excluded.patient_id;
insert into public.care_assignments(case_id,staff_id) values
('10000000-0000-0000-0000-000000000001','70000000-0000-0000-0000-000000000002'),
('70000000-0000-0000-0000-000000000003','70000000-0000-0000-0000-000000000002');
update public.care_cases set stage='ward',version=99,guidance='{"fasting":"OLD"}' where id='10000000-0000-0000-0000-000000000001';
insert into public.patient_receipts(case_id,patient_id,acknowledged_version) values
('10000000-0000-0000-0000-000000000001','70000000-0000-0000-0000-000000000001',99) on conflict(case_id) do update set acknowledged_version=99;
set local role anon;
select pg_temp.expect_error($q$select public.restart_demo('10000000-0000-0000-0000-000000000001',99)$q$,'42501');
set local role authenticated;
select set_config('request.jwt.claim.sub','70000000-0000-0000-0000-000000000001',true);
select pg_temp.expect_error($q$select public.restart_demo('10000000-0000-0000-0000-000000000001',99)$q$,'42501');
select set_config('request.jwt.claim.sub','70000000-0000-0000-0000-000000000002',true);
select pg_temp.expect_error($q$select public.restart_demo('10000000-0000-0000-0000-000000000001',99)$q$,'42501');
reset role;
update public.profiles set demo_staff=true,role='nurse' where id='70000000-0000-0000-0000-000000000002';
set local role authenticated;
select pg_temp.expect_error($q$select public.restart_demo('10000000-0000-0000-0000-000000000001',99)$q$,'42501');
reset role;
update public.profiles set role='doctor',active=false where id='70000000-0000-0000-0000-000000000002';
set local role authenticated;
select pg_temp.expect_error($q$select public.restart_demo('10000000-0000-0000-0000-000000000001',99)$q$,'42501');
reset role;
update public.profiles set active=true where id='70000000-0000-0000-0000-000000000002';
update public.care_assignments set active=false where staff_id='70000000-0000-0000-0000-000000000002';
set local role authenticated;
select pg_temp.expect_error($q$select public.restart_demo('10000000-0000-0000-0000-000000000001',99)$q$,'42501');
reset role;
update public.care_assignments set active=true where staff_id='70000000-0000-0000-0000-000000000002';
set local role authenticated;
select pg_temp.expect_error($q$select public.restart_demo('70000000-0000-0000-0000-000000000003',1)$q$,'42501');
select pg_temp.expect_error($q$select public.restart_demo('10000000-0000-0000-0000-000000000001',null)$q$,'40001');
select public.restart_demo('10000000-0000-0000-0000-000000000001',99);
select pg_temp.expect_count($q$select count(*) from public.care_cases where id='10000000-0000-0000-0000-000000000001' and stage='preparing' and version=100 and guidance->>'fasting'='가상 금식 안내 확인 중' and expected_min>=now()+interval '1 hour' and expected_max-expected_min=interval '30 minutes' and surgery_min=expected_min+interval '1 hour' and rounds_min>surgery_max$q$,1);
select pg_temp.expect_count($q$select count(*) from public.patient_alerts where case_id='10000000-0000-0000-0000-000000000001'$q$,0);
select pg_temp.expect_count($q$select count(*) from public.patient_receipts where case_id='10000000-0000-0000-0000-000000000001'$q$,0);
select pg_temp.expect_count($q$select count(*) from public.care_cases where id='70000000-0000-0000-0000-000000000003' and version=1$q$,1);
select pg_temp.expect_count($q$select count(*) from public.care_assignments where staff_id=auth.uid() and active$q$,2);
select pg_temp.expect_error($q$select public.restart_demo('10000000-0000-0000-0000-000000000001',99)$q$,'40001');
select pg_temp.expect_error($q$select public.update_care_case(id,99,'waiting',expected_min,expected_max,patient_message) from public.care_cases where id='10000000-0000-0000-0000-000000000001'$q$,'40001');
select set_config('request.jwt.claim.sub','70000000-0000-0000-0000-000000000001',true);
select pg_temp.expect_error($q$select public.acknowledge_care('10000000-0000-0000-0000-000000000001',99)$q$,'40001');
select set_config('request.jwt.claim.sub','70000000-0000-0000-0000-000000000002',true);
select public.restart_demo('10000000-0000-0000-0000-000000000001',100);
select pg_temp.expect_count($q$select count(*) from public.care_cases where id='10000000-0000-0000-0000-000000000001' and version=101$q$,1);
reset role;
select pg_temp.expect_count($q$select count(*) from public.audit_events where actor_id='70000000-0000-0000-0000-000000000002' and action='demo_restarted'$q$,2);
rollback;
