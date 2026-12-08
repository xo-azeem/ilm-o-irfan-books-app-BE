# Free books (`is_premium = false`)

## Problem

Admin create/update with **Premium** off failed:

```text
new row for relation "books" violates check constraint "book_no_free_titles"
```

(or a similarly named check that requires `is_premium = true`).

## Fix (database)

Run migration:

`supabase/migrations/20261122120000_allow_free_books.sql`

Or in the **Supabase SQL editor** (staging/production), paste and run that file.

## Fix (Edge Function `get-signed-pdf`) — required for reading

Membership gate must **not** require an entitlement when `books.is_premium` is false:

- Admin → always allow (unchanged)
- `is_premium = false` → allow any authenticated reader
- `is_premium = true` → require live entitlement (unchanged)

**Symptom if missing:** reader opens, then immediately locks with the membership message (`PREMIUM_REQUIRED`).

**Deploy:** see [deploy-get-signed-pdf.md](./deploy-get-signed-pdf.md).

Full source: `supabase/functions/get-signed-pdf/index.ts`

## Fix (mobile app)

The FE treats `is_premium = false` as openable without membership (still requires sign-in). Already shipped in recent AABs.
