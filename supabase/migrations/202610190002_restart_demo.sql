begin;
-- Only an administrator-approved demo clinician assigned to synthetic case A
-- may restart it. Ordinary clinicians, patients and other cases are excluded.
create or replace function public.restart_demo(p_case_id uuid, p_version integer) returns void
language plpgsql security definer set search_path='' as $$
declare c public.care_cases;
  baseline timestamptz := to_timestamp(ceil(extract(epoch from now())/900)*900);
begin
  if not coalesce(public.is_demo_staff(p_case_id),false)
    or not coalesce(public.is_assigned(p_case_id),false) then
    raise exception 'demo approval and assignment required' using errcode='42501';
  end if;
  perform 1 from public.profiles where id=auth.uid() and active and demo_staff and role='doctor' for share;
  if not found then raise exception 'access denied' using errcode='42501'; end if;
  perform 1 from public.care_assignments where case_id=p_case_id and staff_id=auth.uid() and active for share;
  if not found then raise exception 'access denied' using errcode='42501'; end if;
  select * into c from public.care_cases where id=p_case_id for update;
  if not found or p_version is null or c.version<>p_version then
    raise exception 'conflict: refresh required' using errcode='40001';
  end if;
  -- Synthetic demonstration times, not clinical estimates. Keep versions
  -- increasing so delayed edits/acknowledgements cannot restore a past run.
  update public.care_cases set stage='preparing',scheduled_at=baseline+interval '1 hour',
    expected_min=baseline+interval '1 hour',expected_max=baseline+interval '90 minutes',
    surgery_min=baseline+interval '2 hours',surgery_max=baseline+interval '150 minutes',
    rounds_min=baseline+interval '3 hours',rounds_max=baseline+interval '210 minutes',
    meeting_message='확정 일정 없음',
    patient_message='수술 준비 중입니다. 의료진의 안내를 기다려 주세요.',
    guidance='{"fasting":"가상 금식 안내 확인 중","medication":"가상 복약 안내 확인 중 · 투여 전","rounds":"가상 회진 일정 확인 중","meeting":"확정 일정 없음","infusion":"확인된 수액 안내 없음"}'::jsonb,
    version=version+1,updated_at=now() where id=p_case_id;
  -- The UPDATE also produces normal change alerts. Remove those with the
  -- previous run's alerts atomically; care_cases Realtime refreshes all views.
  delete from public.patient_alerts where case_id=p_case_id;
  delete from public.patient_receipts where case_id=p_case_id;
  insert into public.audit_events(actor_id,case_id,action) values(auth.uid(),p_case_id,'demo_restarted');
end $$;
revoke all on function public.restart_demo(uuid,integer) from public,anon;
grant execute on function public.restart_demo(uuid,integer) to authenticated;
commit;
