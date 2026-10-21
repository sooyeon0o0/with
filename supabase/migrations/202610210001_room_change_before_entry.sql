begin;
create or replace function public.change_care_room(p_case_id uuid,p_version integer,p_room_number integer)
returns void language plpgsql security definer set search_path='' as $$
declare c public.care_cases; next_order integer;
begin
  if public.my_role() not in ('nurse','doctor')
    or not coalesce(public.is_assigned(p_case_id),false) then
    raise exception 'assigned clinician required' using errcode='42501';
  end if;
  perform 1 from public.profiles where id=auth.uid() and active and role in ('nurse','doctor') for share;
  if not found then raise exception 'access denied' using errcode='42501'; end if;
  perform 1 from public.care_assignments where case_id=p_case_id and staff_id=auth.uid() and active for share;
  if not found then raise exception 'access denied' using errcode='42501'; end if;
  select * into c from public.care_cases where id=p_case_id for update;
  if not found or p_version is null or p_version<>c.version then
    raise exception 'conflict: refresh required' using errcode='40001';
  end if;
  if c.stage not in ('preparing','moving','waiting') then
    raise exception 'room change forbidden after entry' using errcode='22023';
  end if;
  if p_room_number is null or p_room_number not between 1 and 12 then
    raise exception 'invalid room' using errcode='22023';
  end if;
  perform 1 from public.operating_rooms where number=p_room_number and is_open for share;
  if not found then raise exception 'room is closed or unavailable' using errcode='22023'; end if;
  if c.room_number=p_room_number then return; end if;
  -- Serialize appends to the same destination without changing other patients.
  perform pg_advisory_xact_lock(20261020,p_room_number);
  select coalesce(max(room_order),0)+1 into next_order from public.care_cases where room_number=p_room_number;
  update public.care_cases set room_number=p_room_number,room_order=next_order,
    version=version+1,updated_at=now() where id=p_case_id;
  insert into public.patient_alerts(case_id,case_version,screen,title)
    values(p_case_id,c.version+1,'surgery','수술방 변경 안내');
  insert into public.audit_events(actor_id,case_id,action)
    values(auth.uid(),p_case_id,'room_changed');
end $$;
revoke all on function public.change_care_room(uuid,integer,integer) from public,anon;
grant execute on function public.change_care_room(uuid,integer,integer) to authenticated;
commit;
