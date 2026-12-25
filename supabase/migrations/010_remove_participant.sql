create function public.remove_participant(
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
    raise exception 'cannot_remove_owner';
  end if;

  select role into v_role
  from public.excursion_members
  where excursion_id = p_excursion_id
    and user_id = p_user_id;

  if v_role is distinct from 'PARTICIPANT' then
    raise exception 'not_a_participant';
  end if;

  delete from public.excursion_members
  where excursion_id = p_excursion_id
    and user_id = p_user_id;
end;
$$;

revoke execute on function public.remove_participant(uuid, uuid)
  from public, anon;
grant execute on function public.remove_participant(uuid, uuid)
  to authenticated;