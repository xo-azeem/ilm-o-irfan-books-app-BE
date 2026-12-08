# `books.language` (page-turn binding)

Column on `public.books`: `urdu` | `english` | `arabic` (nullable until set).

The React Native reader uses this — and only this — to decide which way pages turn:

- **Urdu / Arabic** — bound on the right; forward turn is left → right
- **English** — bound on the left; forward turn is right → left

Title script is never used at runtime (romanised Urdu titles are Latin).

## Apply

```bash
# From this repo, against the linked Supabase project:
supabase db push
# or run supabase/migrations/20261207120000_books_language.sql in the SQL editor
```

The migration:

1. Adds `books.language` with a check constraint
2. Backfills Arabic-script titles → `urdu`
3. Recreates `book_list_items` / `admin_book_rows` (when present) so they expose `language`

Romanised Urdu titles stay `null` until an operator sets them in the admin book editor. Publish requires a language.
