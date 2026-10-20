begin;

-- Administrator-managed devices for the single synthetic demonstration case.
create table public.demo_patient_devices (
  device_id uuid primary key references public.profiles(id) on delete cascade,
  case_id uuid not null default '10000000-0000-0000-0000-000000000001'
    references public.care_cases(id) on delete cascade
    check (case_id='10000000-0000-0000-0000-000000000001'),
  active boolean not null default true
);
alter table public.demo_patient_devices enable row level security;
revoke all on public.demo_patient_devices from public, anon, authenticated;
grant select on public.demo_patient_devices to authenticated;
-- Inactive rows remain visible to their device so revocation events can arrive.
create policy own_demo_patient_device on public.demo_patient_devices
  for select to authenticated using (device_id=auth.uid());

create function public.is_demo_patient(target uuid) returns boolean
language sql stable security definer set search_path='' as $$
  select target='10000000-0000-0000-0000-000000000001'
    and public.my_role()='patient'
    and exists(select 1 from auth.users where id=auth.uid() and is_anonymous)
    and exists(select 1 from public.demo_patient_devices
      where device_id=auth.uid() and case_id=target and active);
$$;
revoke all on function public.is_demo_patient(uuid) from public,anon;
grant execute on function public.is_demo_patient(uuid) to authenticated;

create or replace function public.can_read_case(target uuid) returns boolean
language sql stable security definer set search_path='' as $$
  select exists(select 1 from public.care_cases
    where id=target and patient_id=auth.uid() and public.my_role()='patient')
    or public.is_demo_patient(target) or public.is_assigned(target);
$$;

create or replace function public.acknowledge_care(p_case_id uuid,p_version integer) returns void
language plpgsql security definer set search_path='' as $$
declare c public.care_cases;
begin
  select * into c from public.care_cases where id=p_case_id for update;
  if not found or public.my_role() is distinct from 'patient' then
    raise exception 'access denied' using errcode='42501';
  end if;
  if c.patient_id<>auth.uid() then
    if not coalesce(public.is_demo_patient(p_case_id),false) then
      raise exception 'access denied' using errcode='42501';
    end if;
    perform 1 from public.demo_patient_devices
      where device_id=auth.uid() and case_id=p_case_id and active for share;
    if not found then raise exception 'access denied' using errcode='42501'; end if;
  end if;
  perform 1 from public.profiles where id=auth.uid() and active and role='patient' for share;
  if not found then raise exception 'access denied' using errcode='42501'; end if;
  if p_version is null or c.version<>p_version then
    raise exception 'conflict: refresh required' using errcode='40001';
  end if;
  insert into public.patient_receipts(case_id,patient_id,acknowledged_version)
    values(c.id,c.patient_id,c.version)
    on conflict(case_id) do update set patient_id=excluded.patient_id,
      acknowledged_version=excluded.acknowledged_version,acknowledged_at=now();
  insert into public.audit_events(actor_id,case_id,action)
    values(auth.uid(),p_case_id,'patient_acknowledged');
end;
$$;

alter publication supabase_realtime add table public.demo_patient_devices;
commit;
