create function public.get_excursion_members(p_excursion_id uuid)
returns table (
  user_id uuid,
  name text,
  role text,
  joined_at timestamptz
)
language sql
stable
security definer
set search_path = ''
as $$
  select m.user_id, p.name, m.role, m.joined_at
  from public.excursion_members m
  join public.profiles p on p.id = m.user_id
  where m.excursion_id = p_excursion_id
    and public.is_excursion_member(p_excursion_id)
    and (m.role = 'COORDINATOR' or public.is_excursion_coordinator(p_excursion_id))
  order by (m.role = 'COORDINATOR') desc, p.name;
$$;

revoke execute on function public.get_excursion_members(uuid) from public, anon;
grant execute on function public.get_excursion_members(uuid) to authenticated;