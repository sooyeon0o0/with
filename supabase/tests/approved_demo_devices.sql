begin;
create function pg_temp.expect_error(q text,expected text) returns void language plpgsql as $$begin begin execute q;exception when others then if sqlstate=expected then return;end if;raise;end;raise exception 'expected %: %',expected,q;end$$;
create function pg_temp.expect_count(q text,n integer) returns void language plpgsql as $$declare actual bigint;begin execute q into actual;if actual<>n then raise exception 'expected %, got %',n,actual;end if;end$$;
insert into auth.users(id,email) values
('60000000-0000-0000-0000-000000000001','approved-demo-patient@example.test'),
('60000000-0000-0000-0000-000000000002','approved-demo-doctor@example.test');
insert into public.profiles(id,display_name,role) values
('60000000-0000-0000-0000-000000000001','가상 환자','patient'),
('60000000-0000-0000-0000-000000000002','가상 의료진','doctor');
insert into public.care_cases(id,patient_id,display_name,scheduled_at,expected_min,expected_max) values
('10000000-0000-0000-0000-000000000001','60000000-0000-0000-0000-000000000001','가상 A',now(),now(),now()),
('60000000-0000-0000-0000-000000000003','60000000-0000-0000-0000-000000000001','가상 B',now(),now(),now()) on conflict(id) do nothing;
update public.care_cases set stage='preparing' where id='10000000-0000-0000-0000-000000000001';
insert into public.care_assignments(case_id,staff_id) values
('10000000-0000-0000-0000-000000000001','60000000-0000-0000-0000-000000000002'),
('60000000-0000-0000-0000-000000000003','60000000-0000-0000-0000-000000000002');
set local role authenticated;
select set_config('request.jwt.claim.sub','60000000-0000-0000-0000-000000000002',true);
select pg_temp.expect_error($q$select public.update_care_case(id,version,'waiting',expected_min,expected_max,patient_message) from public.care_cases where id='10000000-0000-0000-0000-000000000001'$q$,'42501');
select pg_temp.expect_error($q$update public.profiles set demo_staff=true where id=auth.uid()$q$,'42501');
reset role;
update public.profiles set demo_staff=true where id='60000000-0000-0000-0000-000000000002';
set local role authenticated;
select pg_temp.expect_count($q$select count(*) from public.care_cases where public.is_demo_staff(id)$q$,1);
select public.update_care_case(id,version,'waiting',expected_min,expected_max,patient_message) from public.care_cases where id='10000000-0000-0000-0000-000000000001';
select pg_temp.expect_count($q$select count(*) from public.care_cases where id='10000000-0000-0000-0000-000000000001' and stage='waiting'$q$,1);
select pg_temp.expect_error($q$select public.update_care_case(id,version,'ward',expected_min,expected_max,patient_message) from public.care_cases where id='10000000-0000-0000-0000-000000000001'$q$,'22023');
select pg_temp.expect_error($q$select public.update_care_case(id,version,'waiting',expected_min,expected_max,patient_message) from public.care_cases where id='60000000-0000-0000-0000-000000000003'$q$,'42501');
reset role;
update public.care_assignments set active=false where staff_id='60000000-0000-0000-0000-000000000002';
set local role authenticated;
select pg_temp.expect_error($q$select public.update_care_case('10000000-0000-0000-0000-000000000001',1,'waiting',now(),now(),'x')$q$,'42501');
rollback;
