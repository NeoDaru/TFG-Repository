create function public.update_meeting_point(
  p_meeting_point_id uuid,
  p_name text,
  p_description text,
  p_latitude double precision,
  p_longitude double precision
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_excursion_id uuid;
  v_status text;
begin
  select excursion_id into v_excursion_id
  from public.meeting_points
  where id = p_meeting_point_id;

  if v_excursion_id is null
     or not public.is_excursion_coordinator(v_excursion_id) then
    raise exception 'Not allowed';
  end if;

  if char_length(trim(coalesce(p_name, ''))) = 0 then
    raise exception 'Name is required';
  end if;

  if p_latitude is null or p_longitude is null
     or p_latitude < -90 or p_latitude > 90
     or p_longitude < -180 or p_longitude > 180 then
    raise exception 'invalid_location';
  end if;

  select status into v_status
  from public.excursions
  where id = v_excursion_id;

  if v_status not in ('PLANNED', 'IN_PROGRESS') then
    raise exception 'excursion_closed';
  end if;

  update public.meeting_points
  set name = trim(p_name),
      description = trim(coalesce(p_description, '')),
      latitude = p_latitude,
      longitude = p_longitude
  where id = p_meeting_point_id;
end;
$$;

create function public.delete_meeting_point(p_meeting_point_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_excursion_id uuid;
  v_status text;
begin
  select excursion_id into v_excursion_id
  from public.meeting_points
  where id = p_meeting_point_id;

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

  delete from public.meeting_points
  where id = p_meeting_point_id;
end;
$$;

revoke execute on function public.update_meeting_point(uuid, text, text, double precision, double precision)
  from public, anon;
grant execute on function public.update_meeting_point(uuid, text, text, double precision, double precision)
  to authenticated;

revoke execute on function public.delete_meeting_point(uuid)
  from public, anon;
grant execute on function public.delete_meeting_point(uuid)
  to authenticated;