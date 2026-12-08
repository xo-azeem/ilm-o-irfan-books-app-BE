# Deploy `get-signed-pdf` (free books)

Free titles open in the app, then lock because this Edge Function still
requires a membership for **every** book. Redeploy the function below so
`is_premium = false` skips the entitlement check.

Source of truth in this repo:

`supabase/functions/get-signed-pdf/index.ts`

## Option A — Supabase Dashboard (fastest)

1. Open [Edge Functions](https://supabase.com/dashboard/project/rwnmckrepvycydmtgvcq/functions).
2. Open **`get-signed-pdf`**.
3. Replace the function body with the contents of
   `supabase/functions/get-signed-pdf/index.ts` (or use **Deploy updates** /
   upload if your project uses the bundle UI).
4. Deploy.
5. On a phone signed in **without** membership, open a FREE book → Read now.
   The PDF should load (no immediate lock).

### Minimal edit (if you prefer not to replace the whole file)

Find the membership check that returns `PREMIUM_REQUIRED` and wrap it so free
books skip it:

```ts
const isFree = book.is_premium === false;
if (!isAdmin && !isFree) {
  // existing entitlement check — return PREMIUM_REQUIRED when not entitled
}
```

Do **not** require an entitlement when `is_premium === false`.

## Option B — CLI

```bash
cd D:\Projects\Ilm-o-Irfan-App-BE
npx supabase login
npx supabase functions deploy get-signed-pdf --project-ref rwnmckrepvycydmtgvcq
```

## After deploy

No new AAB is required for this fix — it is server-side. The installed app
will work as soon as the function is live.
