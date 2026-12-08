-- Recorded language of each work (`urdu` | `english` | `arabic`).
--
-- The reader uses this column — and nothing else — to decide page-turn
-- binding: Urdu/Arabic open from the right (forward turn left→right);
-- English opens from the left (forward turn right→left). Title script is
-- never consulted at runtime (romanised Urdu titles are Latin script).

alter table public.books
  add column if not exists language text;

alter table public.books
  drop constraint if exists books_language_check;

alter table public.books
  add constraint books_language_check
  check (language is null or language in ('urdu', 'english', 'arabic'));

comment on column public.books.language is
  'Recorded language of the work: urdu | english | arabic. Drives reader page-turn binding. Null means unset — admin must set before publish.';

-- One-time backfill heuristic only: Arabic-script titles → urdu.
-- Romanised Urdu titles stay null until an operator sets them in admin.
update public.books
set language = 'urdu'
where language is null
  and title ~ '[؀-ۿݐ-ݿࢠ-ࣿﭐ-﷿ﹰ-ﾯ]';

-- Expose `language` on catalog / admin views when those views exist but omit it.
-- Views cannot be ALTERed to add a column; recreate from the live definition
-- by wrapping the prior projection and appending books.language via join when
-- the view already selects from books under a known alias is too fragile.
-- Instead: if a view is a simple SELECT of books columns (+ joins) and the
-- column list is missing language, recreate a minimal extension that selects
-- the old view's rows plus language from books by id.

do $$
declare
  view_name text;
  def text;
begin
  foreach view_name in array array['book_list_items', 'admin_book_rows']
  loop
    if to_regclass('public.' || view_name) is null then
      raise notice '% does not exist yet — skipping language expose', view_name;
      continue;
    end if;

    select pg_get_viewdef(('public.' || view_name)::regclass, true)
      into def;

    if def is null then
      continue;
    end if;

    if def ~* '\ylanguage\y' then
      raise notice '% already exposes language', view_name;
      continue;
    end if;

    -- Recreate as: prior columns + language looked up from books.
    -- Using CREATE OR REPLACE VIEW … AS SELECT v.*, b.language FROM (<old>) v
    -- JOIN books b ON b.id = v.id would duplicate language if books.* was
    -- already expanded. Prefer an explicit outer select of v.* plus language
    -- only when v has no language column (confirmed above).
    execute format(
      'create or replace view public.%I as
         select v.*, b.language
         from (%s) v
         left join public.books b on b.id = v.id',
      view_name,
      rtrim(def, ';')
    );

    raise notice 'recreated % to include books.language', view_name;
  end loop;
end $$;
