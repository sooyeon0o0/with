begin;
-- Align the clinician journey with the 9-step patient journey: 준비 → 대기 (no 이동).
-- Only the preparing transition changes, so the live update_care_case is edited in
-- place instead of being re-declared (keeps every other check exactly as deployed).
-- 'moving' stays valid in the stage check so older rows and clients still parse,
-- and a legacy moving row still advances to waiting.
do $migration$
declare
  def text;
  old_rule constant text := $r$when 'preparing' then 'moving'$r$;
  new_rule constant text := $r$when 'preparing' then 'waiting'$r$;
begin
  def := pg_get_functiondef(
    'public.update_care_case(uuid,integer,text,timestamptz,timestamptz,text)'::regprocedure);
  if (length(def) - length(replace(def, old_rule, ''))) / length(old_rule) <> 1 then
    raise exception 'update_care_case does not have exactly one preparing→moving rule';
  end if;
  execute replace(def, old_rule, new_rule);
end
$migration$;

-- Move any case still in the removed 이동 stage to 대기 (fires the normal stage alert).
update public.care_cases set stage='waiting', version=version+1, updated_at=now() where stage='moving';
commit;
