import assert from 'node:assert/strict';
import {readFile, readdir} from 'node:fs/promises';
import {pathToFileURL} from 'node:url';
const {PGlite} = await import(process.env.PGLITE_MODULE_PATH
  ? pathToFileURL(process.env.PGLITE_MODULE_PATH).href : '@electric-sql/pglite');
const db = new PGlite();
const root = new URL('../', import.meta.url);
const read = path => readFile(new URL(path, root), 'utf8');
const rows = async sql => (await db.query(sql)).rows;
const id = n => `76000000-0000-0000-0000-${String(n).padStart(12,'0')}`;
const caseA = '10000000-0000-0000-0000-000000000001', caseB = id(20);
let checks = 0;
const check = (actual, expected) => { assert.deepEqual(actual, expected); checks++; };
async function asUser(n) {
  await db.exec(`reset role; select set_config('request.jwt.claim.sub','${id(n)}',false); set role authenticated;`);
}
async function denied(sql) {
  await assert.rejects(()=>db.exec(sql), error=>error.code === '42501');
  checks++;
  await db.exec('rollback; reset role;');
}
try {
  await db.exec(`create role anon nologin; create role authenticated nologin;
    create schema auth; create table auth.users(id uuid primary key,email text,
      is_anonymous boolean default false,raw_user_meta_data jsonb default '{}',
      raw_app_meta_data jsonb default '{}',banned_until timestamptz);
    create function auth.uid() returns uuid language sql stable as $$
      select nullif(current_setting('request.jwt.claim.sub',true),'')::uuid $$;
    grant usage on schema auth,public to anon,authenticated;
    grant execute on function auth.uid() to anon,authenticated;
    create publication supabase_realtime;`);
  const latest = '202611260001_patient_alert_reads.sql';
  for (const file of (await readdir(new URL('supabase/migrations/',root))).filter(n=>n.endsWith('.sql') && n!==latest).sort()) {
    await db.exec(await read(`supabase/migrations/${file}`));
  }
  for (const name of ['security','patient_screens','approved_demo_devices','restart_demo']) {
    const sql = await read(`supabase/tests/${name}.sql`);
    await db.exec(sql);
    console.log(`PASS ${name}: ${sql.match(/select pg_temp.expect_/g).length} existing assertions`);
  }
  await db.exec(`insert into auth.users(id,is_anonymous,raw_user_meta_data) values
    ('${id(1)}',true,'{"demo_channel":"patient"}'),
    ('${id(2)}',true,'{"demo_channel":"staff"}'),
    ('${id(3)}',true,'{"demo_channel":"patient"}'),
    ('${id(4)}',true,'{"demo_channel":"patient"}');
    insert into public.profiles(id,display_name,role,demo_staff) values
    ('${id(1)}','가상 A','patient',false),('${id(2)}','가상 의사','doctor',true),
    ('${id(3)}','가상 B','patient',false),('${id(4)}','가상 추가 기기','patient',false);
    insert into public.care_cases(id,patient_id,display_name,scheduled_at,expected_min,expected_max,version) values
    ('${caseA}','${id(1)}','가상 A',now(),now(),now(),20),
    ('${caseB}','${id(3)}','가상 B',now(),now(),now(),5);
    insert into public.care_assignments values('${caseA}','${id(2)}',true);
    insert into public.demo_patient_devices(device_id,case_id) values('${id(4)}','${caseA}');
    insert into public.patient_alerts(id,case_id,case_version,screen,title) values
    ('${id(31)}','${caseA}',19,'surgery','가상 단계'),
    ('${id(32)}','${caseA}',19,'patientDelay','가상 입실'),
    ('${id(33)}','${caseA}',20,'guidance','가상 안내'),
    ('${id(34)}','${caseB}',5,'guidance','다른 가상환자 안내');
    insert into public.patient_receipts(case_id,patient_id,acknowledged_version)
    values('${caseA}','${id(1)}',19);`);
  await db.exec(await read(`supabase/migrations/${latest}`));
  check((await rows('select count(*)::int as n from public.patient_alert_reads'))[0].n,2);
  const beforeCases = await rows('select * from public.care_cases order by id');
  const beforeReceipts = await rows('select * from public.patient_receipts');
  await asUser(1);
  check((await rows('select alert_id from public.patient_alert_reads order by alert_id')),[{alert_id:id(31)},{alert_id:id(32)}]);
  await db.exec(`select public.mark_patient_alert_read('${id(33)}'); select public.mark_patient_alert_read('${id(33)}');`);
  check((await rows('select count(*)::int as n from public.patient_alert_reads'))[0].n,3);
  await db.exec('reset role');
  check((await rows("select count(*)::int as n from public.audit_events where action='patient_alert_read'"))[0].n,1);
  check(await rows('select * from public.care_cases order by id'),beforeCases);
  check(await rows('select * from public.patient_receipts'),beforeReceipts);
  // Same case and same version: only this additional device's chosen ID is read.
  await asUser(4);
  check(await rows('select * from public.patient_alert_reads'),[]);
  await db.exec(`select public.mark_patient_alert_read('${id(31)}')`);
  check(await rows('select patient_id,alert_id from public.patient_alert_reads'),[{patient_id:id(4),alert_id:id(31)}]);
  await denied(`select public.mark_patient_alert_read('${id(34)}')`);
  await asUser(2);
  check(await rows('select * from public.patient_alert_reads'),[]);
  await denied(`select public.mark_patient_alert_read('${id(31)}')`);
  await asUser(3);
  check(await rows('select * from public.patient_alert_reads'),[]);
  await denied(`select public.mark_patient_alert_read('${id(31)}')`);
  await asUser(3);
  await db.exec(`select public.mark_patient_alert_read('${id(34)}')`);
  check((await rows('select count(*)::int as n from public.patient_alert_reads'))[0].n,1);
  await db.exec(`reset role; update public.profiles set active=false where id='${id(4)}'`);
  await asUser(4);
  check(await rows('select * from public.patient_alert_reads'),[]);
  await denied(`select public.mark_patient_alert_read('${id(32)}')`);
  await db.exec(`update public.profiles set active=true where id='${id(4)}';
    update public.demo_patient_devices set active=false where device_id='${id(4)}'`);
  await asUser(4);
  check(await rows('select * from public.patient_alert_reads'),[]);
  await denied(`select public.mark_patient_alert_read('${id(32)}')`);
  for (const query of [
    'select public.mark_patient_alert_read(null)',
    `select public.mark_patient_alert_read('${id(99)}')`,
    `insert into public.patient_alert_reads values('${id(1)}','${id(33)}',now())`,
    'update public.patient_alert_reads set read_at=now()',
    'delete from public.patient_alert_reads',
  ]) { await asUser(1); await denied(query); }
  await db.exec('set role anon');
  await denied('select * from public.patient_alert_reads');
  await db.exec('set role anon');
  await denied(`select public.mark_patient_alert_read('${id(31)}')`);
  await asUser(99);
  await denied(`select public.mark_patient_alert_read('${id(31)}')`);
  await asUser(2);
  await db.exec(`select public.restart_demo('${caseA}',20)`);
  await db.exec('reset role');
  check((await rows(`select count(*)::int as n from public.patient_alert_reads r
    join public.patient_alerts a on a.id=r.alert_id where a.case_id='${caseA}'`))[0].n,0);
  check((await rows('select count(*)::int as n from public.patient_alert_reads'))[0].n,1);
  console.log(`PASS patient alert reads: ${checks} assertions`);
} finally { await db.close(); }
