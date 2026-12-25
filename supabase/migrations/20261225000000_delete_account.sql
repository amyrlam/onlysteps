-- Lets a signed-in person delete their own account, as Apple requires of
-- any app that creates accounts. Deleting the auth user cascades to their
-- profile, memberships, step totals, removals and rejoin requests.
--
-- A group is deleted with its creator (groups.created_by cascades), so a
-- group that still has other people is first handed to whoever joined
-- earliest. A group with nobody else goes away with the account.
create function public.delete_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := auth.uid();
  g record;
  heir uuid;
begin
  if uid is null then
    raise exception 'Not signed in';
  end if;

  for g in
    select id from public.groups where created_by = uid
    union
    select group_id from public.group_members where user_id = uid and role = 'owner'
  loop
    -- Holds off joins (their foreign-key check waits on this lock), so
    -- nobody can join a group in the moment it is found empty and deleted.
    perform 1 from public.groups where id = g.id for update;

    -- Someone can leave between being picked and being promoted, so pick
    -- again until a promotion lands. Once promoted, the row is locked until
    -- this commits, and an owner can't leave.
    loop
      select m.user_id into heir
      from public.group_members m
      where m.group_id = g.id and m.user_id <> uid
      order by (m.role = 'owner') desc, m.joined_at, m.user_id
      limit 1;

      if heir is null then
        delete from public.groups where id = g.id;
        exit;
      end if;

      update public.group_members set role = 'owner' where group_id = g.id and user_id = heir;
      if found then
        update public.groups set created_by = heir where id = g.id and created_by = uid;
        exit;
      end if;
    end loop;
  end loop;

  delete from auth.users where id = uid;
end;
$$;

revoke execute on function public.delete_account() from public, anon;
grant execute on function public.delete_account() to authenticated;
