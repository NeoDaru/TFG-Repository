create table public.meeting_points (
  id uuid primary key default gen_random_uuid(),
  excursion_id uuid not null references public.excursions(id) on delete cascade,
  name text not null check (char_length(name) between 1 and 100),
  description text not null default '' check (char_length(description) <= 300),
  latitude double precision not null check (latitude between -90 and 90),
  longitude double precision not null check (longitude between -180 and 180),
  created_at timestamptz not null default now()
);

create index meeting_points_excursion_id_idx on public.meeting_points (excursion_id);

alter table public.meeting_points enable row level security;

create policy "members view meeting points" on public.meeting_points
  for select to authenticated
  using (public.is_excursion_member(excursion_id));

create function public.create_meeting_point(
  p_excursion_id uuid,
  p_name text,
  p_description text,
  p_latitude double precision,
  p_longitude double precision
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_status text;
  v_id uuid;
begin
  if not public.is_excursion_coordinator(p_excursion_id) then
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
  where id = p_excursion_id;

  if v_status not in ('PLANNED', 'IN_PROGRESS') then
    raise exception 'excursion_closed';
  end if;

  insert into public.meeting_points (excursion_id, name, description, latitude, longitude)
  values (
    p_excursion_id,
    trim(p_name),
    trim(coalesce(p_description, '')),
    p_latitude,
    p_longitude
  )
  returning id into v_id;

  return v_id;
end;
$$;

grant select on public.meeting_points to authenticated;
grant all on public.meeting_points to service_role;

revoke execute on function public.create_meeting_point(uuid, text, text, double precision, double precision)
  from public, anon;
grant execute on function public.create_meeting_point(uuid, text, text, double precision, double precision)
  to authenticated;