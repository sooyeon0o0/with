// Uses the existing SQL-test dependency; no application dependency is added.
// node scripts/test-demo-staff-approval.mjs
// If PGlite is installed elsewhere, set PGLITE_MODULE_PATH to its entry file.
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { pathToFileURL } from 'node:url';
const { PGlite } = await import(process.env.PGLITE_MODULE_PATH
  ? pathToFileURL(process.env.PGLITE_MODULE_PATH).href : '@electric-sql/pglite');
const root = new URL('../', import.meta.url);
const db = new PGlite();
let checks = 0;
const check = (actual, expected) => { assert.deepEqual(actual, expected); checks++; };
const id = n => `71000000-0000-0000-0000-${String(n).padStart(12, '0')}`;
const caseA = '10000000-0000-0000-0000-000000000001';
const caseB = id(20);
const template = await readFile(new URL('supabase/add_demo_staff_device.sql', root), 'utf8');
const approve = n => db.exec(template.replaceAll('STAFF_DEVICE_UUID', id(n)));
const rows = async sql => (await db.query(sql)).rows;
async function denied(n, code) {
  await assert.rejects(approve(n), error => error.code === code);
  checks++;
  await db.exec('rollback; reset role;');
}
async function snapshot() {
  const result = {};
  for (const table of ['care_cases', 'patient_receipts', 'patient_alerts', 'staff_notes', 'audit_events']) {
    result[table] = await rows(`select * from public.${table} order by 1`);
  }
  result.oldProfiles = await rows(`select * from public.profiles where id in ('${id(1)}','${id(2)}') order by id`);
  result.oldAssignments = await rows(`select * from public.care_assignments where staff_id='${id(2)}' order by case_id`);
  return result;
}
try {
  await db.exec(`create role anon nologin; create role authenticated nologin;
    create schema auth;
    create table auth.users(id uuid primary key,email text,is_anonymous boolean default false,raw_user_meta_data jsonb default '{}');
    create function auth.uid() returns uuid language sql stable as $$
      select nullif(current_setting('request.jwt.claim.sub',true),'')::uuid $$;
    grant usage on schema auth,public to anon,authenticated;
    grant execute on function auth.uid() to anon,authenticated;
    create publication supabase_realtime;`);
  for (const file of ['202610150001_demo', '202610180001_patient_screens',
    '202610190001_approved_demo_devices', '202610190002_restart_demo', '202612170001_remove_moving_stage']) {
    await db.exec(await readFile(new URL(`supabase/migrations/${file}.sql`, root), 'utf8'));
  }
  // Run all existing permission and transition suites in the same PostgreSQL engine.
  for (const file of ['security', 'patient_screens', 'approved_demo_devices', 'restart_demo']) {
    const sql = await readFile(new URL(`supabase/tests/${file}.sql`, root), 'utf8');
    await db.exec(sql);
    console.log(`PASS ${file}: ${sql.match(/select pg_temp.expect_/g).length} existing assertions`);
  }
  for (let n = 1; n <= 8; n++) {
    const channel = n === 1 || n === 5 ? 'patient' : 'staff';
    await db.query(`insert into auth.users values($1,$2,$3,$4)`,
      [id(n), `device-${n}@example.test`, n !== 6, { demo_channel: channel }]);
  }
  await denied(3, '55000'); // No existing synthetic patient case.
  await db.exec(`insert into public.profiles(id,display_name,role,demo_staff) values
    ('${id(1)}','가상환자','patient',false),('${id(2)}','기존의료진','doctor',true),
    ('${id(7)}','일반의사','doctor',false),('${id(8)}','환자역할','patient',false);
    insert into public.care_cases(id,patient_id,display_name,scheduled_at,expected_min,expected_max,version) values
    ('${caseA}','${id(1)}','가상 A',now(),now(),now(),12),
    ('${caseB}','${id(1)}','가상 B',now(),now(),now(),4);
    insert into public.care_assignments values('${caseA}','${id(2)}',true);
    insert into public.patient_receipts(case_id,patient_id,acknowledged_version) values('${caseA}','${id(1)}',12);
    insert into public.patient_alerts(case_id,case_version,screen,title) values('${caseA}',12,'guidance','가상 알림');
    insert into public.staff_notes(case_id,internal_note) values('${caseA}','가상 내부 메모');`);
  const before = await snapshot();
  for (const n of [1, 5, 6, 7, 8, 99]) await denied(n, '42501');
  for (const role of ['anon', 'authenticated']) {
    await db.exec(`set role ${role};`);
    await denied(3, '42501'); // No client may execute the administrator's script.
  }
  check(await rows(`select id from public.profiles where id in ('${id(3)}','${id(4)}')`), []);
  await approve(3);
  await approve(4);
  check(await snapshot(), before); // Includes patient identity, versions and all old approvals.
  check(await rows(`select staff_id from public.care_assignments where case_id='${caseA}' and active order by staff_id`),
    [2, 3, 4].map(n => ({ staff_id: id(n) })));
  check(await rows(`select * from public.care_assignments where case_id='${caseB}'`), []);
  const approved = await rows('select * from public.profiles order by id');
  const assigned = await rows('select * from public.care_assignments order by case_id,staff_id');
  await approve(3);
  check(await rows('select * from public.profiles order by id'), approved);
  check(await rows('select * from public.care_assignments order by case_id,staff_id'), assigned);
  await db.exec(`update public.profiles set active=false where id='${id(3)}';
    update public.care_assignments set active=false where staff_id='${id(3)}';`);
  await approve(3);
  check(await rows('select * from public.profiles order by id'), approved);
  check(await snapshot(), before);
  for (const n of [2, 3, 4]) {
    await db.exec(`set role authenticated; select set_config('request.jwt.claim.sub','${id(n)}',false);`);
    check(await rows('select id from public.care_cases'), [{ id: caseA }]);
    check((await rows(`select public.is_demo_staff('${caseA}') as allowed`))[0].allowed, true);
    const stage = n === 2 ? 'waiting' : n === 3 ? 'entered' : 'anesthesia';
    await db.exec(`select public.update_care_case(id,version,'${stage}',expected_min,expected_max,patient_message)
      from public.care_cases where id='${caseA}'; reset role;`);
    check((await rows(`select stage from public.care_cases where id='${caseA}'`))[0].stage, stage);
  }
  await db.exec(`set role authenticated; select set_config('request.jwt.claim.sub','${id(1)}',false);`);
  check((await rows(`select id from public.care_cases where id='${caseA}'`)).length, 1);
  // Seeded room-display patients B~H are linked too; other cases are not.
  await db.exec(`reset role;
    insert into public.care_cases(id,patient_id,display_name,scheduled_at,expected_min,expected_max,version) values
    ('10000000-0000-0000-0000-000000000002','${id(1)}','가상환자 B',now(),now(),now(),1),
    ('10000000-0000-0000-0000-000000000003','${id(1)}','다른 사례',now(),now(),now(),1);`);
  await approve(4);
  check(await rows(`select case_id from public.care_assignments where staff_id='${id(4)}' and active order by case_id`),
    [caseA, '10000000-0000-0000-0000-000000000002'].map(case_id => ({ case_id })));
  check(await rows(`select * from public.care_assignments where case_id in ('${caseB}','10000000-0000-0000-0000-000000000003')`), []);
  console.log(`PASS additive approval: ${checks} assertions; existing devices and data preserved`);
} finally {
  await db.close();
}
