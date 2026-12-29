create function public.update_schedule(
  p_schedule_id uuid,
  p_meeting_point_id uuid,
  p_scheduled_at timestamptz,
  p_label text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_excursion_id uuid;
  v_new_excursion_id uuid;
  v_status text;
begin
  select p.excursion_id into v_excursion_id
  from public.schedules s
  join public.meeting_points p on p.id = s.meeting_point_id
  where s.id = p_schedule_id;

  if v_excursion_id is null
     or not public.is_excursion_coordinator(v_excursion_id) then
    raise exception 'Not allowed';
  end if;

  if p_scheduled_at is null then
    raise exception 'invalid_time';
  end if;

  select excursion_id into v_new_excursion_id
  from public.meeting_points
  where id = p_meeting_point_id;

  if v_new_excursion_id is distinct from v_excursion_id then
    raise exception 'invalid_meeting_point';
  end if;

  select status into v_status
  from public.excursions
  where id = v_excursion_id;

  if v_status not in ('PLANNED', 'IN_PROGRESS') then
    raise exception 'excursion_closed';
  end if;

  begin
    update public.schedules
    set meeting_point_id = p_meeting_point_id,
        scheduled_at = p_scheduled_at,
        label = trim(coalesce(p_label, ''))
    where id = p_schedule_id;
  exception when unique_violation then
    raise exception 'duplicate_schedule';
  end;
end;
$$;

create function public.delete_schedule(p_schedule_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_excursion_id uuid;
  v_status text;
begin
  select p.excursion_id into v_excursion_id
  from public.schedules s
  join public.meeting_points p on p.id = s.meeting_point_id
  where s.id = p_schedule_id;

  if v_excursion_id is null
     or not public.is_excursion_coordinator(v_excursion_id) then
    raise exception 'Not allowed';
  end if;

  select status into v_status
  from public.excursions
  where id = v_excursion_id;

  if v_status not in ('PLANNED', 'IN_PROGRESS') then
    raise exception 'excursion_closed';
  end if;

  delete from public.schedules
  where id = p_schedule_id;
end;
$$;

revoke execute on function public.update_schedule(uuid, uuid, timestamptz, text)
  from public, anon;
grant execute on function public.update_schedule(uuid, uuid, timestamptz, text)
  to authenticated;

revoke execute on function public.delete_schedule(uuid)
  from public, anon;
grant execute on function public.delete_schedule(uuid)
  to authenticated;