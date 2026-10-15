begin;

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null check (length(display_name) between 1 and 80),
  role text not null check (role in ('patient','nurse','doctor','guardian')),
  active boolean not null default true
);
create table public.care_cases (
  id uuid primary key default gen_random_uuid(),
  patient_id uuid not null references public.profiles(id),
  display_name text not null,
  stage text not null default 'preparing'
    check (stage in ('preparing','moving','waiting','entered','anesthesia','surgery','recovery','ward')),
  scheduled_at timestamptz not null,
  expected_min timestamptz not null,
  expected_max timestamptz not null,
  patient_message text not null default '의료진 안내를 기다려 주세요.' check (length(patient_message) <= 500),
  version integer not null default 1,
  updated_at timestamptz not null default now(),
  check (expected_min <= expected_max)
);
create index care_cases_patient on public.care_cases(patient_id);
create table public.care_assignments (
  case_id uuid not null references public.care_cases(id) on delete cascade,
  staff_id uuid not null references public.profiles(id),
  active boolean not null default true,
  primary key(case_id, staff_id)
);
create index assignments_staff on public.care_assignments(staff_id, active);
create table public.staff_notes (
  case_id uuid primary key references public.care_cases(id) on delete cascade,
  internal_note text not null default '' check (length(internal_note) <= 1000),
  updated_at timestamptz not null default now()
);
create table public.patient_receipts (
  case_id uuid primary key references public.care_cases(id) on delete cascade,
  patient_id uuid not null references public.profiles(id),
  acknowledged_version integer not null,
  acknowledged_at timestamptz not null default now()
);
create table public.audit_events (
  id bigint generated always as identity primary key,
  actor_id uuid not null,
  case_id uuid not null,
  action text not null,
  occurred_at timestamptz not null default now()
);

-- Roles and assignments are administrator-managed, never sourced from user_metadata.
create function public.my_role() returns text
language sql stable security definer set search_path = '' as $$
  select role from public.profiles where id = auth.uid() and active;
$$;
create function public.is_assigned(target uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select public.my_role() in ('nurse','doctor') and exists (
    select 1 from public.care_assignments
    where case_id = target and staff_id = auth.uid() and active
  );
$$;
create function public.can_read_case(target uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.care_cases
    where id = target and patient_id = auth.uid() and public.my_role() = 'patient')
    or public.is_assigned(target);
$$;

alter table public.profiles enable row level security;
alter table public.care_cases enable row level security;
alter table public.care_assignments enable row level security;
alter table public.staff_notes enable row level security;
alter table public.patient_receipts enable row level security;
alter table public.audit_events enable row level security;
revoke all on public.profiles, public.care_cases, public.care_assignments,
  public.staff_notes, public.patient_receipts, public.audit_events from anon, authenticated;
grant select on public.profiles, public.care_cases, public.care_assignments,
  public.staff_notes, public.patient_receipts to authenticated;
create policy own_profile on public.profiles for select to authenticated using (id = auth.uid());
create policy permitted_case on public.care_cases for select to authenticated using (public.can_read_case(id));
-- Keep inactive own assignment rows visible so revocation emits a change event.
create policy own_assignment on public.care_assignments for select to authenticated using (staff_id = auth.uid());
create policy assigned_notes on public.staff_notes for select to authenticated using (public.is_assigned(case_id));
create policy permitted_receipt on public.patient_receipts for select to authenticated using (public.can_read_case(case_id));

-- No client DML grants: all mutations go through these explicitly authorized RPCs.
create function public.update_care_case(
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
    if (p_stage in ('moving','waiting','entered','ward') and r <> 'nurse')
      or (p_stage in ('anesthesia','surgery','recovery') and r <> 'doctor') then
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
create function public.acknowledge_care(p_case_id uuid, p_version integer) returns void
language plpgsql security definer set search_path = '' as $$
declare c public.care_cases;
begin
  select * into c from public.care_cases where id=p_case_id for update;
  if not found or c.patient_id <> auth.uid() or public.my_role() is distinct from 'patient' then
    raise exception 'access denied' using errcode='42501';
  end if;
  if p_version is null or c.version <> p_version then raise exception 'conflict: refresh required' using errcode='40001'; end if;
  insert into public.patient_receipts(case_id,patient_id,acknowledged_version)
    values(c.id,auth.uid(),c.version)
    on conflict(case_id) do update set acknowledged_version=excluded.acknowledged_version, acknowledged_at=now();
  insert into public.audit_events(actor_id,case_id,action) values(auth.uid(),p_case_id,'patient_acknowledged');
end;
$$;
revoke all on function public.my_role(), public.is_assigned(uuid), public.can_read_case(uuid),
  public.update_care_case(uuid,integer,text,timestamptz,timestamptz,text), public.acknowledge_care(uuid,integer) from public, anon;
grant execute on function public.my_role(), public.is_assigned(uuid), public.can_read_case(uuid),
  public.update_care_case(uuid,integer,text,timestamptz,timestamptz,text), public.acknowledge_care(uuid,integer) to authenticated;

-- Postgres Changes uses SELECT RLS. No internal notes are published.
alter publication supabase_realtime add table public.care_cases, public.patient_receipts,
  public.care_assignments, public.profiles;
commit;
