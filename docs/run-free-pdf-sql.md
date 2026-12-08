# Make free books readable (SQL — do this now)

The app opens the reader, then locks because `get-signed-pdf` still demands a
membership. Until that Edge Function is redeployed, run this SQL so free books
can load via Storage.

## Steps

1. Open https://supabase.com/dashboard/project/rwnmckrepvycydmtgvcq/sql/new
2. Paste **everything** below
3. Click **Run**
4. Confirm success (no error)
5. Install the next app AAB that includes the free-PDF fallback (or ask for a new build)

```sql
create or replace function public.free_book_pdf_path(p_book_id uuid)
returns text
language sql
stable
security definer
set search_path = public
as $$
  select nullif(b.pdf_path, '')
  from public.books b
  where b.id = p_book_id
    and b.is_published = true
    and b.is_premium = false
    and b.pdf_path is not null
  limit 1;
$$;

revoke all on function public.free_book_pdf_path(uuid) from public;
grant execute on function public.free_book_pdf_path(uuid) to authenticated;

drop policy if exists "free_published_pdfs_select" on storage.objects;

create policy "free_published_pdfs_select"
on storage.objects
for select
to authenticated
using (
  bucket_id = 'pdfs'
  and exists (
    select 1
    from public.books b
    where b.is_published = true
      and b.is_premium = false
      and b.pdf_path is not null
      and (
        name = b.pdf_path
        or name = regexp_replace(b.pdf_path, '^pdfs/', '')
        or ('pdfs/' || name) = b.pdf_path
      )
  )
);
```

## Check free books exist

```sql
select id, title, is_premium, pdf_path is not null as has_pdf
from books
where is_premium = false and is_published = true
limit 20;
```

If this returns **no rows**, admin “free” did not stick — fix those rows first.
