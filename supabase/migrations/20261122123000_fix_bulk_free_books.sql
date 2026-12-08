-- Allow admin bulk "make free" and confirm free rows can be written.
-- Run in the Supabase SQL editor after 20261122120000_allow_free_books.sql.

-- 1) Sanity: no CHECK on books should still mention is_premium.
--    (Empty result = good.)
-- select conname, pg_get_constraintdef(oid)
-- from pg_constraint
-- where conrelid = 'public.books'::regclass and contype = 'c'
--   and pg_get_constraintdef(oid) ~* 'is_premium';

-- 2) Replace bulk RPC so p_is_premium = false is applied (not skipped).
create or replace function public.admin_bulk_update_books(
  p_ids uuid[],
  p_is_published boolean default null,
  p_is_premium boolean default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_updated integer := 0;
begin
  if p_ids is null or cardinality(p_ids) = 0 then
    return jsonb_build_object('updated', 0, 'skipped', 0);
  end if;

  if p_is_published is null and p_is_premium is null then
    return jsonb_build_object('updated', 0, 'skipped', cardinality(p_ids));
  end if;

  update public.books b
  set
    is_published = coalesce(p_is_published, b.is_published),
    is_premium = coalesce(p_is_premium, b.is_premium),
    updated_at = timezone('utc', now())
  where b.id = any (p_ids);

  get diagnostics v_updated = row_count;

  return jsonb_build_object(
    'updated', v_updated,
    'skipped', greatest(cardinality(p_ids) - v_updated, 0)
  );
end;
$$;

revoke all on function public.admin_bulk_update_books(uuid[], boolean, boolean) from public;
grant execute on function public.admin_bulk_update_books(uuid[], boolean, boolean) to authenticated;
