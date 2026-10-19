begin;
-- Admin-only approval of an anonymous device for the single synthetic case.
-- This flag is not writable by authenticated clients and does not grant assignment.
alter table public.profiles add column demo_staff boolean not null default false;
create function public.is_demo_staff(target uuid) returns boolean
language sql stable security definer set search_path='' as $$
  select target='10000000-0000-0000-0000-000000000001'::uuid
    and exists(select 1 from public.profiles where id=auth.uid()
      and role='doctor' and active and demo_staff);
$$;
revoke all on function public.is_demo_staff(uuid) from public,anon;
grant execute on function public.is_demo_staff(uuid) to authenticated;
create or replace function public.update_care_case(
  p_case_id uuid, p_version integer, p_stage text,
  p_expected_min timestamptz, p_expected_max timestamptz, p_message text
) returns void
language plpgsql security definer set search_path = '' as $$
declare old public.care_cases; r text; next_stage text;
begin
  r := public.my_role();
  if not coalesce(public.is_assigned(p_case_id),false) then
    raise exception '担当外 / access denied' using errcode = '42501';
  end if;
  -- Serialize with admin revocation and competing writes.
  perform 1 from public.care_assignments where case_id=p_case_id and staff_id=auth.uid() and active for share;
  if not found then raise exception 'access denied' using errcode='42501'; end if;
  select * into old from public.care_cases where id=p_case_id for update;
  if p_version is null or old.version <> p_version then raise exception 'conflict: refresh required' using errcode='40001'; end if;
  if p_stage is null or p_expected_min is null or p_expected_max is null or p_message is null
    or p_expected_min > p_expected_max or length(p_message)>500 then
    raise exception 'invalid input' using errcode='22023';
  end if;
  next_stage := case old.stage
    when 'preparing' then 'moving' when 'moving' then 'waiting'
    when 'waiting' then 'entered' when 'entered' then 'anesthesia'
    when 'anesthesia' then 'surgery' when 'surgery' then 'recovery'
    when 'recovery' then 'ward' else null end;
  if p_stage <> old.stage then
    if p_stage <> coalesce(next_stage,'') then raise exception 'invalid transition' using errcode='22023'; end if;
    if not public.is_demo_staff(p_case_id) and ((p_stage in ('moving','waiting','entered','ward') and r <> 'nurse')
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
