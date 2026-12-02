begin;
-- Extend the allowed journey while retaining the latest version and access checks.
alter table public.care_cases drop constraint care_cases_stage_check;
alter table public.care_cases add constraint care_cases_stage_check check (stage in ('preparing','moving','waiting','entered','anesthesia','surgery','recovery','ward','inpatient','discharged'));
create or replace function public.update_care_case(
  p_case_id uuid, p_version integer, p_stage text,
  p_expected_min timestamptz, p_expected_max timestamptz, p_message text
) returns void
language plpgsql security definer set search_path = '' as $$
declare old public.care_cases; r text; next_stage text; headers jsonb; client_label text; agent_kind text;
begin
  r := public.my_role();
  if not coalesce(public.is_assigned(p_case_id),false) then
    raise exception '担当外 / access denied' using errcode = '42501';
  end if;
  -- Serialize with admin revocation and competing writes.
  perform 1 from public.care_assignments where case_id=p_case_id and staff_id=auth.uid() and active for share;
  if not found then raise exception 'access denied' using errcode='42501'; end if;
  select * into old from public.care_cases where id=p_case_id for update;
  if p_version is null or old.version <> p_version then
    -- Server logs survive the rejected transaction. Never log raw headers/payload.
    begin
      headers := coalesce(nullif(current_setting('request.headers',true),''),'{}')::jsonb;
    exception when invalid_text_representation then
      headers := '{}'::jsonb;
    end;
    client_label := headers->>'x-client-info';
    if client_label is null or client_label !~ '^gyeot/(patient|staff)-(web|android|ios|windows|linux|macos|fuchsia)/1$' then
      client_label := 'legacy-or-external';
    else
      client_label := split_part(client_label,'/',2);
    end if;
    agent_kind := case
      when lower(headers->>'user-agent') like '%mozilla%' then 'browser'
      when lower(headers->>'user-agent') like '%dart%' then 'dart'
      when lower(headers->>'user-agent') like '%node%' then 'node'
      when lower(headers->>'user-agent') like '%curl%' then 'curl'
      when lower(headers->>'user-agent') like '%python%' then 'python'
      else 'unknown' end;
    raise log 'gyeot_rpc_conflict %', jsonb_build_object(
      'operation','update_care_case','result','version_conflict',
      'actor_id',auth.uid(),'case_id',p_case_id,
      'requested_version',p_version,'current_version',old.version,
      'client_label',client_label,'agent_kind',agent_kind);
    raise exception 'conflict: refresh required' using errcode='40001';
  end if;
  if p_stage is null or p_expected_min is null or p_expected_max is null or p_message is null
    or p_expected_min > p_expected_max or length(p_message)>500 then
    raise exception 'invalid input' using errcode='22023';
  end if;
  next_stage := case old.stage
    when 'preparing' then 'moving' when 'moving' then 'waiting'
    when 'waiting' then 'entered' when 'entered' then 'anesthesia'
    when 'anesthesia' then 'surgery' when 'surgery' then 'recovery'
    when 'recovery' then 'ward' when 'ward' then 'inpatient'
    when 'inpatient' then 'discharged' else null end;
  if p_stage <> old.stage then
    if p_stage <> coalesce(next_stage,'') then raise exception 'invalid transition' using errcode='22023'; end if;
    if not public.is_demo_staff(p_case_id) and ((p_stage in ('moving','waiting','entered','ward','inpatient','discharged') and r <> 'nurse')
      or (p_stage in ('anesthesia','surgery','recovery') and r <> 'doctor')) then
      raise exception 'role cannot change this stage' using errcode='42501';
    end if;
  end if;
  if r <> 'doctor' and (p_expected_min <> old.expected_min or p_expected_max <> old.expected_max
    or p_message <> old.patient_message) then
    raise exception 'doctor approval required' using errcode='42501';
  end if;
  update public.care_cases set stage=p_stage, expected_min=p_expected_min,
    expected_max=p_expected_max, patient_message=p_message,
    version=version+1, updated_at=now() where id=p_case_id;
  insert into public.audit_events(actor_id,case_id,action) values(auth.uid(),p_case_id,'care_updated');
end;
$$;
commit;
