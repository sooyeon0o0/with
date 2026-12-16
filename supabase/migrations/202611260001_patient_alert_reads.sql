begin;

-- Reading one notification is distinct from acknowledging all current care.
create table public.patient_alert_reads (
  patient_id uuid not null references public.profiles(id) on delete cascade,
  alert_id uuid not null references public.patient_alerts(id) on delete cascade,
  read_at timestamptz not null default now(),
  primary key (patient_id, alert_id)
);
alter table public.patient_alert_reads enable row level security;
revoke all on public.patient_alert_reads from public, anon, authenticated;
grant select on public.patient_alert_reads to authenticated;
create policy own_accessible_alert_read on public.patient_alert_reads
  for select to authenticated using (
    patient_id = auth.uid() and public.my_role() = 'patient'
    and exists (select 1 from public.patient_alerts a
      where a.id = alert_id and public.can_read_case(a.case_id))
  );

-- Preserve previously confirmed notifications for the receipt's owner only.
insert into public.patient_alert_reads(patient_id, alert_id, read_at)
select r.patient_id, a.id, r.acknowledged_at
from public.patient_receipts r
join public.patient_alerts a on a.case_id = r.case_id
  and a.case_version <= r.acknowledged_version;

create function public.mark_patient_alert_read(p_alert_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare target_case uuid;
begin
  perform 1 from public.profiles
    where id = auth.uid() and active and role = 'patient' for share;
  if not found then raise exception 'access denied' using errcode = '42501'; end if;
  select a.case_id into target_case from public.patient_alerts a
    where a.id = p_alert_id;
  if not found or not coalesce(public.can_read_case(target_case), false) then
    raise exception 'access denied' using errcode = '42501';
  end if;
  perform 1 from public.care_cases where id = target_case for share;
  perform 1 from public.patient_alerts
    where id = p_alert_id and case_id = target_case for share;
  if not found then raise exception 'access denied' using errcode = '42501'; end if;
  if coalesce(public.is_demo_patient(target_case), false) then
    perform 1 from public.demo_patient_devices
      where device_id = auth.uid() and case_id = target_case and active for share;
    if not found then raise exception 'access denied' using errcode = '42501'; end if;
  end if;
  -- Revalidate after acquiring the case lock, including patient reassignment.
  if not coalesce(public.can_read_case(target_case), false) then
    raise exception 'access denied' using errcode = '42501';
  end if;
  insert into public.patient_alert_reads(patient_id, alert_id)
    values(auth.uid(), p_alert_id) on conflict do nothing;
  if found then
    insert into public.audit_events(actor_id, case_id, action)
      values(auth.uid(), target_case, 'patient_alert_read');
  end if;
end;
$$;
revoke all on function public.mark_patient_alert_read(uuid) from public, anon;
grant execute on function public.mark_patient_alert_read(uuid) to authenticated;
alter publication supabase_realtime add table public.patient_alert_reads;

commit;
