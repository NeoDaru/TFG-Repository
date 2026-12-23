create table public.schedules (
  id uuid primary key default gen_random_uuid(),
  meeting_point_id uuid not null references public.meeting_points(id) on delete cascade,
  scheduled_at timestamptz not null,
  label text not null default '' check (char_length(label) <= 100),
  created_at timestamptz not null default now(),
  unique (meeting_point_id, scheduled_at)
);

create index schedules_meeting_point_id_idx on public.schedules (meeting_point_id);

alter table public.schedules enable row level security;

create policy "members view schedules" on public.schedules
  for select to authenticated
  using (
    exists (
      select 1 from public.meeting_points p
      where p.id = schedules.meeting_point_id
    )
  );

create function public.create_schedule(
  p_meeting_point_id uuid,
  p_scheduled_at timestamptz,
  p_label text
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_excursion_id uuid;
  v_status text;
  v_id uuid;
begin
  select excursion_id into v_excursion_id
  from public.meeting_points
  where id = p_meeting_point_id;

  if v_excursion_id is null
     or not public.is_excursion_coordinator(v_excursion_id) then
    raise exception 'Not allowed';
  end if;

  if p_scheduled_at is null then
    raise exception 'invalid_time';
  end if;

  select status into v_status
  from public.excursions
  where id = v_excursion_id;

  if v_status not in ('PLANNED', 'IN_PROGRESS') then
    raise exception 'excursion_closed';
  end if;

  begin
    insert into public.schedules (meeting_point_id, scheduled_at, label)
    values (p_meeting_point_id, p_scheduled_at, trim(coalesce(p_label, '')))
    returning id into v_id;
  exception when unique_violation then
    raise exception 'duplicate_schedule';
  end;

  return v_id;
end;
$$;

grant select on public.schedules to authenticated;
grant all on public.schedules to service_role;

revoke execute on function public.create_schedule(uuid, timestamptz, text)
  from public, anon;
grant execute on function public.create_schedule(uuid, timestamptz, text)
  to authenticated;