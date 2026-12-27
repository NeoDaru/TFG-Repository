create table public.excursion_groups (
  id uuid primary key default gen_random_uuid(),
  excursion_id uuid not null references public.excursions(id) on delete cascade,
  name text not null check (char_length(name) between 1 and 100),
  created_at timestamptz not null default now()
);

create unique index excursion_groups_excursion_name_idx
  on public.excursion_groups (excursion_id, lower(name));

create table public.group_coordinators (
  group_id uuid not null references public.excursion_groups(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  primary key (group_id, user_id)
);

alter table public.excursion_groups enable row level security;
alter table public.group_coordinators enable row level security;

create policy "coordinators view groups" on public.excursion_groups
  for select to authenticated
  using (public.is_excursion_coordinator(excursion_id));

create policy "coordinators view group coordinators" on public.group_coordinators
  for select to authenticated
  using (
    exists (
      select 1 from public.excursion_groups g
      where g.id = group_coordinators.group_id
    )
  );

create function public.create_group(
  p_excursion_id uuid,
  p_name text,
  p_coordinator_ids uuid[]
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_status text;
  v_requested int;
  v_valid int;
  v_id uuid;
begin
  if not public.is_excursion_coordinator(p_excursion_id) then
    raise exception 'Not allowed';
  end if;

  if char_length(trim(coalesce(p_name, ''))) = 0 then
    raise exception 'Name is required';
  end if;

  select count(distinct c) into v_requested
  from unnest(coalesce(p_coordinator_ids, '{}')) as c;

  if v_requested = 0 then
    raise exception 'coordinator_required';
  end if;

  select count(*) into v_valid
  from public.excursion_members m
  where m.excursion_id = p_excursion_id
    and m.role = 'COORDINATOR'
    and m.user_id in (select distinct c from unnest(p_coordinator_ids) as c);

  if v_valid <> v_requested then
    raise exception 'invalid_coordinator';
  end if;

  select status into v_status
  from public.excursions
  where id = p_excursion_id;

  if v_status not in ('PLANNED', 'IN_PROGRESS') then
    raise exception 'excursion_closed';
  end if;

  begin
    insert into public.excursion_groups (excursion_id, name)
    values (p_excursion_id, trim(p_name))
    returning id into v_id;
  exception when unique_violation then
    raise exception 'duplicate_group';
  end;

  insert into public.group_coordinators (group_id, user_id)
  select distinct v_id, c from unnest(p_coordinator_ids) as c;

  return v_id;
end;
$$;

create or replace function public.change_excursion_status(
  p_excursion_id uuid,
  p_new_status text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_current text;
begin
  if not public.is_excursion_coordinator(p_excursion_id) then
    raise exception 'Not allowed';
  end if;

  select status into v_current
  from public.excursions
  where id = p_excursion_id
  for update;

  if not coalesce(
    (v_current = 'PLANNED' and p_new_status in ('IN_PROGRESS', 'CANCELLED'))
    or (v_current = 'IN_PROGRESS' and p_new_status = 'FINISHED'),
    false
  ) then
    raise exception 'invalid_transition';
  end if;

  if p_new_status = 'IN_PROGRESS' and exists (
    select 1 from public.excursion_groups g
    where g.excursion_id = p_excursion_id
      and not exists (
        select 1 from public.group_coordinators gc
        where gc.group_id = g.id
      )
  ) then
    raise exception 'groups_without_coordinator';
  end if;

  update public.excursions
  set status = p_new_status
  where id = p_excursion_id;

  if p_new_status in ('FINISHED', 'CANCELLED') then
    delete from public.excursion_access_codes
    where excursion_id = p_excursion_id;
  end if;
end;
$$;

grant select on public.excursion_groups, public.group_coordinators to authenticated;
grant all on public.excursion_groups, public.group_coordinators to service_role;

revoke execute on function public.create_group(uuid, text, uuid[]) from public, anon;
grant execute on function public.create_group(uuid, text, uuid[]) to authenticated;