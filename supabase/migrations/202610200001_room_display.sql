begin;
alter table public.care_cases
  add column room_number smallint check (room_number between 1 and 12),
  add column room_order smallint check (room_order > 0),
  add column sex text check (sex in ('F','M')),
  add column age smallint check (age between 0 and 130),
  add column department_code text,
  add column surgeon_name text;

create table public.operating_rooms (
  number smallint primary key check (number between 1 and 12),
  is_open boolean not null,
  is_cleaning boolean not null default false
);
alter table public.operating_rooms enable row level security;
revoke all on public.operating_rooms from anon, authenticated;
grant select on public.operating_rooms to authenticated;
create policy staff_rooms on public.operating_rooms for select to authenticated
  using (public.my_role() in ('doctor','nurse'));
alter publication supabase_realtime add table public.operating_rooms;
commit;
