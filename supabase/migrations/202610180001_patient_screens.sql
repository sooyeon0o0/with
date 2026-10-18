begin;
alter table public.care_cases
  add column guidance jsonb not null default '{}'::jsonb check(jsonb_typeof(guidance)='object'),
  add column surgery_min timestamptz,
  add column surgery_max timestamptz,
  add column rounds_min timestamptz,
  add column rounds_max timestamptz,
  add column meeting_message text not null default '확정 일정 없음' check(length(meeting_message)<=500),
  add constraint surgery_range check ((surgery_min is null and surgery_max is null) or (surgery_min is not null and surgery_max is not null and surgery_min<=surgery_max)),
  add constraint rounds_range check ((rounds_min is null and rounds_max is null) or (rounds_min is not null and rounds_max is not null and rounds_min<=rounds_max));

create table public.patient_alerts(
  id uuid primary key default gen_random_uuid(),
  case_id uuid not null references public.care_cases(id) on delete cascade,
  case_version integer not null,
  screen text not null check(screen in ('surgery','guidance','patientDelay','patientAfterSchedule')),
  title text not null,
  created_at timestamptz not null default now(),
  unique(case_id,case_version,screen)
);
create index patient_alerts_case on public.patient_alerts(case_id,created_at desc);
alter table public.patient_alerts enable row level security;
revoke all on public.patient_alerts from anon,authenticated;
grant select on public.patient_alerts to authenticated;
create policy permitted_alert on public.patient_alerts for select to authenticated using(public.can_read_case(case_id));

create function public.publish_patient_update(p_case_id uuid,p_version integer,p_kind text,p_payload jsonb)
returns void language plpgsql security definer set search_path='' as $$
declare c public.care_cases; r text;
begin
  r:=public.my_role();
  if not coalesce(public.is_assigned(p_case_id),false) then raise exception 'access denied' using errcode='42501'; end if;
  perform 1 from public.care_assignments where case_id=p_case_id and staff_id=auth.uid() and active for share;
  if not found then raise exception 'access denied' using errcode='42501'; end if;
  select * into c from public.care_cases where id=p_case_id for update;
  if p_version is null or p_version<>c.version then raise exception 'conflict' using errcode='40001'; end if;
  if p_payload is null or jsonb_typeof(p_payload)<>'object' then raise exception 'invalid payload' using errcode='22023'; end if;
  if p_kind='guidance' then
    if p_payload='{}'::jsonb or exists(select 1 from jsonb_each(p_payload) e where e.key not in ('fasting','medication','rounds','meeting','infusion') or jsonb_typeof(e.value)<>'string' or length(e.value#>>'{}')>500)
    then raise exception 'invalid guidance' using errcode='22023'; end if;
    update public.care_cases set guidance=guidance||p_payload,version=version+1,updated_at=now() where id=p_case_id;
  elsif p_kind='schedule' then
    if r<>'doctor' then raise exception 'doctor approval required' using errcode='42501'; end if;
    if not (p_payload ?& array['surgery_min','surgery_max','rounds_min','rounds_max','meeting']) or
      exists(select 1 from jsonb_each(p_payload) e where e.key not in ('surgery_min','surgery_max','rounds_min','rounds_max','meeting') or jsonb_typeof(e.value)<>'string') or length(p_payload->>'meeting')>500
    then raise exception 'invalid schedule' using errcode='22023'; end if;
    if (p_payload->>'surgery_min')::timestamptz>(p_payload->>'surgery_max')::timestamptz or
      (p_payload->>'rounds_min')::timestamptz>(p_payload->>'rounds_max')::timestamptz
    then raise exception 'invalid range' using errcode='22023'; end if;
    update public.care_cases set surgery_min=(p_payload->>'surgery_min')::timestamptz,
      surgery_max=(p_payload->>'surgery_max')::timestamptz,
      rounds_min=(p_payload->>'rounds_min')::timestamptz,rounds_max=(p_payload->>'rounds_max')::timestamptz,
      meeting_message=p_payload->>'meeting',version=version+1,updated_at=now() where id=p_case_id;
  else raise exception 'unknown update' using errcode='22023'; end if;
  insert into public.audit_events(actor_id,case_id,action) values(auth.uid(),p_case_id,p_kind||'_updated');
end $$;
revoke all on function public.publish_patient_update(uuid,integer,text,jsonb) from public,anon;
grant execute on function public.publish_patient_update(uuid,integer,text,jsonb) to authenticated;

create function public.notify_patient_change() returns trigger
language plpgsql security definer set search_path='' as $$
begin
  if new.stage is distinct from old.stage then
    insert into public.patient_alerts(case_id,case_version,screen,title) values(new.id,new.version,'surgery','수술 진행 단계 변경');
  end if;
  if new.guidance is distinct from old.guidance then
    insert into public.patient_alerts(case_id,case_version,screen,title) values(new.id,new.version,'guidance','금식·복약·회진·면담 안내 갱신');
  end if;
  if new.expected_min is distinct from old.expected_min or new.expected_max is distinct from old.expected_max or new.patient_message is distinct from old.patient_message then
    insert into public.patient_alerts(case_id,case_version,screen,title) values(new.id,new.version,'patientDelay','입실 예상시간·지연 안내 변경');
  end if;
  if new.surgery_min is distinct from old.surgery_min or new.surgery_max is distinct from old.surgery_max or new.rounds_min is distinct from old.rounds_min or new.rounds_max is distinct from old.rounds_max or new.meeting_message is distinct from old.meeting_message then
    insert into public.patient_alerts(case_id,case_version,screen,title) values(new.id,new.version,'patientAfterSchedule','수술·회진·면담 일정 변경');
  end if;
  return new;
end $$;
revoke all on function public.notify_patient_change() from public,anon,authenticated;
create trigger care_patient_alert after update on public.care_cases for each row execute function public.notify_patient_change();
alter publication supabase_realtime add table public.patient_alerts;
commit;
