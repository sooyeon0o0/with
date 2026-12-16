// Uses PGLITE_MODULE_PATH like the other SQL regression runners.
import assert from 'node:assert/strict';
import { readFile, readdir } from 'node:fs/promises';
import { pathToFileURL } from 'node:url';
const { PGlite } = await import(process.env.PGLITE_MODULE_PATH
  ? pathToFileURL(process.env.PGLITE_MODULE_PATH).href : '@electric-sql/pglite');
const root = new URL('../', import.meta.url);
const db = new PGlite();
const read = path => readFile(new URL(path, root), 'utf8');
const rows = async sql => (await db.query(sql)).rows;
const id = n => `74000000-0000-0000-0000-${String(n).padStart(12, '0')}`;
const caseA = '10000000-0000-0000-0000-000000000001', caseB = id(20);
let checks = 0;
const check = (value, expected) => { assert.deepEqual(value, expected); checks++; };
const template = await read('supabase/add_demo_patient_device.sql');
const approve = n => db.exec(template.replaceAll('PATIENT_DEVICE_UUID', id(n)));
async function denied(action, code = '42501') {
  await assert.rejects(action, error => error.code === code);
  checks++;
  await db.exec('rollback; reset role;');
}
async function asUser(n) {
  await db.exec(`reset role; select set_config('request.jwt.claim.sub','${id(n)}',false); set role authenticated;`);
}
try {
  await db.exec(`create role anon nologin; create role authenticated nologin;
    create schema auth; create table auth.users(id uuid primary key,email text,
      is_anonymous boolean default false,raw_user_meta_data jsonb default '{}');
    create function auth.uid() returns uuid language sql stable as $$
      select nullif(current_setting('request.jwt.claim.sub',true),'')::uuid $$;
    grant usage on schema auth,public to anon,authenticated;
    grant execute on function auth.uid() to anon,authenticated;
    create publication supabase_realtime;`);
  const migrations = (await readdir(new URL('supabase/migrations/', root))).filter(n=>n.endsWith('.sql')).sort();
  for (const name of migrations) await db.exec(await read(`supabase/migrations/${name}`));
  for (const name of ['security','patient_screens','approved_demo_devices','restart_demo']) {
    const sql = await read(`supabase/tests/${name}.sql`);
    await db.exec(sql);
    console.log(`PASS ${name}: ${sql.match(/select pg_temp.expect_/g).length} existing assertions`);
  }
  for (let n = 1; n <= 8; n++) {
    await db.query('insert into auth.users values($1,$2,$3,$4)',
      [id(n), `device-${n}@example.test`, n !== 6, {demo_channel:n===2||n===5?'staff':'patient'}]);
  }
  await denied(()=>approve(3),'55000');
  await db.exec(`insert into public.profiles(id,display_name,role,demo_staff) values
    ('${id(1)}','가상 A','patient',false),('${id(2)}','기존 의료진','doctor',true),
    ('${id(7)}','가상 B','patient',false),('${id(8)}','간호사','nurse',false);
    insert into public.care_cases(id,patient_id,display_name,scheduled_at,expected_min,expected_max,version) values
    ('${caseA}','${id(1)}','가상 A',now(),now(),now(),20),
    ('${caseB}','${id(7)}','가상 B',now(),now(),now(),5);
    insert into public.care_assignments values('${caseA}','${id(2)}',true);
    insert into public.staff_notes(case_id,internal_note) values('${caseA}','내부 가상 메모');
    insert into public.patient_alerts(case_id,case_version,screen,title) values('${caseA}',20,'guidance','가상 안내');`);
  const before = await rows('select * from public.care_cases order by id');
  const staffBefore = await rows('select * from public.care_assignments');
  for (const n of [2,5,6,7,8,99]) await denied(()=>approve(n));
  for (const role of ['anon','authenticated']) {
    await db.exec(`set role ${role}`);
    await denied(()=>approve(3));
  }
  await approve(3); await approve(4); await approve(3);
  check((await rows('select * from public.demo_patient_devices')).length,2);
  check(await rows('select * from public.care_cases order by id'),before);
  check(await rows('select * from public.care_assignments'),staffBefore);
  for (const n of [1,3,4]) {
    await asUser(n);
    check(await rows('select id from public.care_cases'),[{id:caseA}]);
    check((await rows('select * from public.patient_alerts')).length,1);
    check(await rows('select * from public.staff_notes'),[]);
    await db.exec(`select public.acknowledge_care('${caseA}',20)`);
    check((await rows('select patient_id,acknowledged_version from public.patient_receipts')),
      [{patient_id:id(1),acknowledged_version:20}]);
  }
  await asUser(3);
  check((await rows('select device_id from public.demo_patient_devices')),[{device_id:id(3)}]);
  for (const query of [
    `update public.demo_patient_devices set active=true`,
    `insert into public.demo_patient_devices(device_id) values('${id(5)}')`,
    `delete from public.demo_patient_devices`,
    `select public.update_care_case('${caseA}',20,'waiting',now(),now(),'x')`,
    `select public.restart_demo('${caseA}',20)`,
    `select public.change_care_room('${caseA}',20,1)`,
    `select public.acknowledge_care('${caseB}',5)`]) {
    await asUser(3); await denied(()=>db.exec(query));
  }
  await asUser(3); await denied(()=>db.exec(`select public.acknowledge_care('${caseA}',19)`),'40001');
  await db.exec(`update public.demo_patient_devices set active=false where device_id='${id(3)}'`);
  await asUser(3);
  check(await rows('select id from public.care_cases'),[]);
  check((await rows('select active from public.demo_patient_devices')),[{active:false}]);
  await denied(()=>db.exec(`select public.acknowledge_care('${caseA}',20)`));
  await asUser(1); check((await rows('select id from public.care_cases')).length,1);
  await asUser(4); check((await rows('select id from public.care_cases')).length,1);
  await db.exec('reset role'); await approve(3);
  await db.exec(`update public.profiles set active=false where id='${id(3)}'`);
  await asUser(3); check(await rows('select id from public.care_cases'),[]);
  await denied(()=>db.exec(`select public.acknowledge_care('${caseA}',20)`));
  await approve(3);
  await db.exec(`update auth.users set is_anonymous=false where id='${id(3)}'`);
  await asUser(3); check(await rows('select id from public.care_cases'),[]);
  await db.exec('reset role');
  await denied(()=>db.exec(`insert into public.demo_patient_devices values('${id(5)}','${caseB}',true)`),'23514');
  check(await rows('select * from public.care_cases order by id'),before);
  check(await rows('select * from public.care_assignments'),staffBefore);
  check((await rows('select actor_id from public.audit_events order by id')).map(r=>r.actor_id),[id(1),id(3),id(4)]);
  console.log(`PASS multiple patient devices: ${checks} assertions`);
} finally { await db.close(); }
