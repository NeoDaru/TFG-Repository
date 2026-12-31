create function public.promote_to_coordinator(
  p_excursion_id uuid,
  p_user_id uuid
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_status text;
  v_role text;
begin
  if not public.is_excursion_coordinator(p_excursion_id) then
    raise exception 'Not allowed';
  end if;

  select status into v_status
  from public.excursions
  where id = p_excursion_id;

  if v_status not in ('PLANNED', 'IN_PROGRESS') then
    raise exception 'excursion_closed';
  end if;

  select role into v_role
  from public.excursion_members
  where excursion_id = p_excursion_id
    and user_id = p_user_id;

  if v_role is distinct from 'PARTICIPANT' then
    raise exception 'not_a_participant';
  end if;

  update public.excursion_members
  set role = 'COORDINATOR'
  where excursion_id = p_excursion_id
    and user_id = p_user_id;
end;
$$;

create function public.demote_coordinator(
  p_excursion_id uuid,
  p_user_id uuid
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_status text;
  v_owner_id uuid;
  v_role text;
begin
  if not public.is_excursion_coordinator(p_excursion_id) then
    raise exception 'Not allowed';
  end if;

  select status, owner_id into v_status, v_owner_id
  from public.excursions
  where id = p_excursion_id;

  if v_status not in ('PLANNED', 'IN_PROGRESS') then
    raise exception 'excursion_closed';
  end if;

  if p_user_id = v_owner_id then
    raise exception 'cannot_demote_owner';
  end if;

  if p_user_id = auth.uid() then
    raise exception 'cannot_demote_self';
  end if;

  select role into v_role
  from public.excursion_members
  where excursion_id = p_excursion_id
    and user_id = p_user_id;

  if v_role is distinct from 'COORDINATOR' then
    raise exception 'not_a_coordinator';
  end if;

  insert into public.group_coordinators (group_id, user_id)
  select g.id, v_owner_id
  from public.excursion_groups g
  where g.excursion_id = p_excursion_id
    and exists (
      select 1 from public.group_coordinators gc
      where gc.group_id = g.id and gc.user_id = p_user_id
    )
    and not exists (
      select 1 from public.group_coordinators gc
      where gc.group_id = g.id and gc.user_id <> p_user_id
    );

  delete from public.group_coordinators gc
  using public.excursion_groups g
  where gc.group_id = g.id
    and g.excursion_id = p_excursion_id
    and gc.user_id = p_user_id;

  update public.excursion_members
  set role = 'PARTICIPANT'
  where excursion_id = p_excursion_id
    and user_id = p_user_id;
end;
$$;

revoke execute on function public.promote_to_coordinator(uuid, uuid)
  from public, anon;
grant execute on function public.promote_to_coordinator(uuid, uuid)
  to authenticated;

revoke execute on function public.demote_coordinator(uuid, uuid)
  from public, anon;
grant execute on function public.demote_coordinator(uuid, uuid)
  to authenticated;