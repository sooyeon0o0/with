// PGLITE_MODULE_PATH points to the existing isolated SQL-test dependency.
import assert from 'node:assert/strict';
import { readFile, readdir } from 'node:fs/promises';
import { pathToFileURL } from 'node:url';
const { PGlite } = await import(process.env.PGLITE_MODULE_PATH
  ? pathToFileURL(process.env.PGLITE_MODULE_PATH).href : '@electric-sql/pglite');
const db = new PGlite();
const root = new URL('../', import.meta.url);
const read = path => readFile(new URL(path, root), 'utf8');
const patient = '79000000-0000-0000-0000-000000000001';
const staff = '79000000-0000-0000-0000-000000000002';
const outsider = '79000000-0000-0000-0000-000000000003';
const caseId = '10000000-0000-0000-0000-000000000001';
const notices = [];
const logs = () => notices.filter(n => n.message.startsWith('gyeot_rpc_conflict '))
  .map(n => JSON.parse(n.message.slice('gyeot_rpc_conflict '.length)));
const call = (version, extra = '') => db.exec(`do $$ begin
  perform public.update_care_case('${caseId}',${version},'preparing',now(),now(),'PRIVATE_MESSAGE');
  ${extra}
end $$`, { onNotice: n => notices.push(n) });
const snapshot = async () => {
  await db.exec('reset role');
  return (await db.query(`select row_to_json(c) as row from public.care_cases c where id='${caseId}'`)).rows;
};
const asUser = async (id, headers) => {
  await db.exec('reset role');
  await db.query("select set_config('request.jwt.claim.sub',$1,false),set_config('request.headers',$2,false)", [id, headers]);
  await db.exec('set role authenticated');
};
try {
  await db.exec(`create role anon nologin; create role authenticated nologin;
    create schema auth; create table auth.users(id uuid primary key,email text,
      is_anonymous boolean default false,raw_user_meta_data jsonb default '{}');
    create function auth.uid() returns uuid language sql stable as $$
      select nullif(current_setting('request.jwt.claim.sub',true),'')::uuid $$;
    grant usage on schema auth,public to anon,authenticated;
    grant execute on function auth.uid() to anon,authenticated;
    create publication supabase_realtime; set client_min_messages=log;`);
  for (const name of (await readdir(new URL('supabase/migrations/', root))).filter(n => n.endsWith('.sql')).sort()) {
    await db.exec(await read(`supabase/migrations/${name}`));
  }
  for (const name of ['security','patient_screens','approved_demo_devices','restart_demo']) {
    await db.exec(await read(`supabase/tests/${name}.sql`));
    console.log(`PASS existing ${name}`);
  }
  await db.exec(`insert into auth.users(id) values('${patient}'),('${staff}'),('${outsider}');
    insert into public.profiles(id,display_name,role,demo_staff) values
      ('${patient}','가상환자','patient',false),('${staff}','가상의료진','doctor',true),
      ('${outsider}','담당 외','doctor',false);
    insert into public.care_cases(id,patient_id,display_name,scheduled_at,expected_min,expected_max,version)
      values('${caseId}','${patient}','가상 A',now(),now(),now(),12);
    insert into public.care_assignments values('${caseId}','${staff}',true);`);
  const before = await snapshot();
  const privateHeaders = { authorization:'SECRET_TOKEN', 'x-forwarded-for':'192.0.2.1',
    referer:'https://example.test/PRIVATE_PATH', 'x-client-info':'gyeot/staff-web/1', 'user-agent':'Mozilla/5.0 PRIVATE_UA' };
  await asUser(staff, JSON.stringify(privateHeaders));
  await assert.rejects(call(11), e => e.code === '40001' && e.message === 'conflict: refresh required');
  assert.deepEqual(logs()[0], {operation:'update_care_case',result:'version_conflict',actor_id:staff,
    case_id:caseId,requested_version:11,current_version:12,client_label:'staff-web',agent_kind:'browser'});
  assert.deepEqual(await snapshot(), before); // Rejection rolls back writes, not the log message.
  for (const [headers, label, agent] of [
    ['{}','legacy-or-external','unknown'],
    ['not-json','legacy-or-external','unknown'],
    [JSON.stringify({'x-client-info':'PRIVATE_LABEL\nFORGED_LOG','user-agent':'curl/8.0'}),'legacy-or-external','curl'],
    [JSON.stringify({'x-client-info':'gyeot/patient-android/1','user-agent':'Dart/3'}),'patient-android','dart'],
  ]) {
    await asUser(staff, headers);
    await assert.rejects(call('null'), e => e.code === '40001');
    assert.equal(logs().at(-1).client_label, label);
    assert.equal(logs().at(-1).agent_kind, agent);
    assert.equal(logs().at(-1).requested_version, null);
  }
  const count = logs().length;
  for (const user of [outsider, patient]) {
    await asUser(user, JSON.stringify(privateHeaders));
    await assert.rejects(call(11), e => e.code === '42501');
    assert.equal(logs().length, count); // Spoofing the label never grants permission or leaks versions.
  }
  await asUser(staff, '{}');
  await call(12);
  assert.equal(logs().length, count); // Successful writes do not generate diagnostic noise.
  await db.exec('reset role');
  assert.equal((await db.query(`select version from public.care_cases where id='${caseId}'`)).rows[0].version,13);
  const logged = JSON.stringify(logs());
  for (const secret of ['SECRET_TOKEN','192.0.2.1','PRIVATE_PATH','PRIVATE_UA','PRIVATE_LABEL','PRIVATE_MESSAGE']) {
    assert.ok(!logged.includes(secret));
  }
  console.log('PASS diagnostics: actor/source/version, rollback, null/legacy/malformed headers, spoofed labels, access denial, payload redaction, successful write');
} finally { await db.close(); }
