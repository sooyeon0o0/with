// Run with PGLITE_MODULE_PATH, like test-demo-staff-approval.mjs.
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { pathToFileURL } from 'node:url';
const { PGlite } = await import(process.env.PGLITE_MODULE_PATH
  ? pathToFileURL(process.env.PGLITE_MODULE_PATH).href : '@electric-sql/pglite');
const db = new PGlite();
const root = new URL('../', import.meta.url);
const sql = path => readFile(new URL(path, root), 'utf8');
const rows = async query => (await db.query(query)).rows;
const patient = '73000000-0000-0000-0000-000000000001';
const staff = '73000000-0000-0000-0000-000000000002';
const ordinary = '73000000-0000-0000-0000-000000000003';
const outsider = '73000000-0000-0000-0000-000000000004';
const caseA = '10000000-0000-0000-0000-000000000001';
async function asUser(id) {
  await db.exec(`reset role; select set_config('request.jwt.claim.sub','${id}',false); set role authenticated;`);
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
  for (const name of ['202610150001_demo','202610180001_patient_screens',
    '202610190001_approved_demo_devices','202610190002_restart_demo','202610200001_room_display',
    '202610200002_change_care_room','202610210001_room_change_before_entry','202612170001_remove_moving_stage']) {
    await db.exec(await sql(`supabase/migrations/${name}.sql`));
  }
  for (const name of ['security','patient_screens','approved_demo_devices','restart_demo']) {
    await db.exec(await sql(`supabase/tests/${name}.sql`));
    console.log(`PASS existing ${name}`);
  }
  await db.exec(`insert into auth.users(id) values('${patient}'),('${staff}'),('${ordinary}'),('${outsider}');
    insert into public.profiles(id,display_name,role,demo_staff) values
    ('${patient}','가상환자 A','patient',false),('${staff}','승인된 시연 의료진','doctor',true),
    ('${ordinary}','일반 의료진','doctor',false),('${outsider}','담당 외','doctor',false);
    insert into public.care_cases(id,patient_id,display_name,scheduled_at,expected_min,expected_max,
      patient_message,version) values('${caseA}','${patient}','가상환자 A',now(),now(),now(), '기존 안내 보존',30);
    insert into public.care_assignments values('${caseA}','${staff}',true),('${caseA}','${ordinary}',true);
    insert into public.patient_receipts(case_id,patient_id,acknowledged_version) values('${caseA}','${patient}',30);`);
  const before = (await rows(`select patient_id,scheduled_at,expected_min,expected_max,patient_message,guidance from public.care_cases where id='${caseA}'`))[0];
  const seed = await sql('supabase/seed_room_display.sql');
  await db.exec(seed);
  assert.deepEqual((await rows(`select patient_id,scheduled_at,expected_min,expected_max,patient_message,guidance from public.care_cases where id='${caseA}'`))[0], before);
  assert.equal((await rows('select * from public.care_cases')).length,8);
  assert.deepEqual(await rows('select stage,count(*)::int n from public.care_cases group by stage order by stage'),
    [{stage:'recovery',n:3},{stage:'surgery',n:2},{stage:'waiting',n:3}]);
  assert.deepEqual((await rows('select room_number from public.care_cases order by display_name')).map(r=>r.room_number),[1,1,2,5,5,6,8,9]);
  assert.deepEqual((await rows('select age from public.care_cases order by display_name')).map(r=>r.age),[45,60,33,52,41,37,58,48]);
  assert.deepEqual((await rows('select number from public.operating_rooms where not is_open order by number')).map(r=>r.number),[3,7,11]);
  assert.deepEqual((await rows('select number from public.operating_rooms where is_cleaning order by number')).map(r=>r.number),[2,10]);
  assert.equal((await rows("select * from public.profiles where id::text like '72000000-%' and active")).length,0);
  assert.equal((await rows("select * from auth.users where id::text like '72000000-%' and banned_until='infinity'")).length,7);
  const snapshot = await rows('select * from public.care_cases order by id');
  await db.exec(seed);
  assert.deepEqual(await rows('select * from public.care_cases order by id'),snapshot);
  assert.equal((await rows('select * from public.patient_receipts')).length,1);
  await asUser(patient);
  assert.equal((await rows('select * from public.care_cases')).length,1);
  assert.equal((await rows('select * from public.operating_rooms')).length,0);
  await asUser(staff);
  assert.equal((await rows('select * from public.care_cases')).length,8);
  assert.equal((await rows('select * from public.operating_rooms')).length,12);
  await asUser(ordinary);
  assert.equal((await rows('select * from public.care_cases')).length,1);
  await asUser(outsider);
  assert.equal((await rows('select * from public.care_cases')).length,0);
  await assert.rejects(db.exec("insert into public.operating_rooms values(12,true,true)"),e=>e.code==='42501');
  await db.exec('reset role;');
  await db.exec(`update public.care_cases set stage='preparing',version=version+1 where id='${caseA}'`);
  const version = (await rows(`select version from public.care_cases where id='${caseA}'`))[0].version;
  const others = await rows(`select * from public.care_cases where id<>'${caseA}' order by id`);
  const unchanged = (await rows(`select to_jsonb(c)-array['room_number','room_order','version','updated_at'] as data from public.care_cases c where id='${caseA}'`))[0];
  const move = (room,v=version) => db.exec(`select public.change_care_room('${caseA}',${v},${room})`);
  await asUser(patient);
  await assert.rejects(move(6),e=>e.code==='42501');
  await asUser(outsider);
  await assert.rejects(move(6),e=>e.code==='42501');
  await asUser(staff);
  for (const room of ['null',0,13,3,7,11]) await assert.rejects(move(room),e=>e.code==='22023');
  await move(6);
  const moved = (await rows(`select room_number,room_order,version from public.care_cases where id='${caseA}'`))[0];
  assert.deepEqual(moved,{room_number:6,room_order:2,version:version+1});
  await assert.rejects(move(8),e=>e.code==='40001');
  await move(6,version+1); // Same room is a no-op.
  assert.deepEqual((await rows(`select room_number,room_order,version from public.care_cases where id='${caseA}'`))[0],moved);
  await asUser(patient);
  assert.equal((await rows('select room_number from public.care_cases'))[0].room_number,6);
  assert.equal((await rows("select * from public.patient_alerts where title='수술방 변경 안내'")).length,1);
  await db.exec(`reset role; update public.profiles set role='nurse' where id='${ordinary}';`);
  await asUser(ordinary);
  await move(8,version+1); // Both assigned clinical roles may change placement.
  await db.exec('reset role;');
  assert.deepEqual(await rows(`select * from public.care_cases where id<>'${caseA}' order by id`),others);
  assert.deepEqual((await rows(`select to_jsonb(c)-array['room_number','room_order','version','updated_at'] as data from public.care_cases c where id='${caseA}'`))[0],unchanged);
  assert.equal((await rows("select * from public.audit_events where action='room_changed'")).length,2);
  await db.exec(`update public.care_assignments set active=false where case_id='${caseA}' and staff_id='${staff}'`);
  await asUser(staff);
  await assert.rejects(move(6,version+2),e=>e.code==='42501');
  await db.exec('reset role; set role anon;');
  await assert.rejects(db.query('select * from public.care_cases'),e=>e.code==='42501');
  await assert.rejects(move(6,version+2),e=>e.code==='42501');
  // An old UI or direct RPC call cannot bypass the phase rule, even for doctors.
  for (const role of ['nurse','doctor']) {
    for (const stage of ['entered','anesthesia','surgery','recovery','ward']) {
      await db.exec(`reset role; update public.profiles set role='${role}' where id='${ordinary}';
        update public.care_cases set stage='${stage}',version=version+1 where id='${caseA}'`);
      const before = (await rows(`select * from public.care_cases where id='${caseA}'`))[0];
      const counts = await rows('select (select count(*) from public.patient_alerts) as alerts,(select count(*) from public.audit_events) as audits');
      await asUser(ordinary);
      await assert.rejects(move(6,before.version),e=>e.code==='22023' && e.message.includes('after entry'));
      await db.exec('reset role;');
      assert.deepEqual((await rows(`select * from public.care_cases where id='${caseA}'`))[0],before);
      assert.deepEqual(await rows('select (select count(*) from public.patient_alerts) as alerts,(select count(*) from public.audit_events) as audits'),counts);
    }
  }
  for (const stage of ['preparing','moving','waiting']) {
    await db.exec(`reset role; update public.care_cases set stage='${stage}',version=version+1 where id='${caseA}'`);
    const before = (await rows(`select room_number,version from public.care_cases where id='${caseA}'`))[0];
    const destination = before.room_number===6 ? 8 : 6;
    await asUser(ordinary);
    await move(destination,before.version);
    assert.equal((await rows(`select room_number from public.care_cases where id='${caseA}'`))[0].room_number,destination);
  }
  console.log('PASS room phase policy: nurse/doctor denied entered through ward without row/alert/audit changes; preparing/moving/waiting allowed');
  console.log('PASS room change: clinician roles, invalid/closed rooms, queue append, stale requests, no-op, patient alert/read, revocation and other data preservation');
  console.log('PASS room fixture: screenshot data, repeat run, A preservation, inactive identities and role isolation');
} finally { await db.close(); }
