-- Allow free catalogue titles (is_premium = false).
--
-- The admin book editor and bulk tools can mark a book free. A CHECK
-- constraint named along the lines of `book_no_free_titles` / `books_no_free_titles`
-- was rejecting those writes with:
--   new row for relation "books" violates check constraint "…"
--
-- Drop every check on public.books whose definition requires is_premium,
-- then leave is_premium as a normal boolean (true = membership, false = free).

do $$
declare
  r record;
begin
  for r in
    select c.conname
    from pg_constraint c
    join pg_class t on t.oid = c.conrelid
    join pg_namespace n on n.oid = t.relnamespace
    where n.nspname = 'public'
      and t.relname = 'books'
      and c.contype = 'c'
      and pg_get_constraintdef(c.oid) ~* 'is_premium'
  loop
    execute format('alter table public.books drop constraint %I', r.conname);
    raise notice 'dropped books check constraint %', r.conname;
  end loop;
end $$;

comment on column public.books.is_premium is
  'true = membership required to open; false = free for signed-in readers';
