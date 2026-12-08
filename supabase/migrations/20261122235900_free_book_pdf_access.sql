-- Free books: let signed-in readers fetch the PDF without get-signed-pdf.
--
-- 1) RPC returns pdf_path only for published free titles.
-- 2) Storage SELECT policy allows those objects for the authenticated role.
--
-- The mobile app calls this when get-signed-pdf returns PREMIUM_REQUIRED,
-- so free titles work even before the Edge Function is redeployed.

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

-- Storage: authenticated users may read objects that belong to a free book.
-- Paths in books.pdf_path may be "pdfs/…" or bare object keys.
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
