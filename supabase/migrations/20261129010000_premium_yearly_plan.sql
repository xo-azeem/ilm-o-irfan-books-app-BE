-- Yearly premium plan (Play product premium_yearly / base plan yearly).
-- Charged: PKR 9,500 (Pakistan) / USD 100 (other countries) via Play regional pricing.
-- Catalogue price_cents is PKR 950000; the paywall button always uses the store priceString.

insert into public.plans (
  code,
  name,
  price_cents,
  currency,
  interval,
  features,
  revenuecat_product_id,
  play_store_product_id,
  is_active,
  sort_order
)
select
  'premium_yearly',
  'Yearly',
  950000,
  'PKR',
  'year',
  coalesce(
    (
      select features
      from public.plans
      where code = 'premium_monthly'
      limit 1
    ),
    '["Unlimited access to all books","Offline downloads"]'::jsonb
  ),
  'premium_yearly',
  'premium_yearly',
  true,
  0
where not exists (
  select 1 from public.plans where code = 'premium_yearly'
);

-- Keep yearly listed ahead of monthly when both are active.
update public.plans
set sort_order = 0,
    updated_at = now()
where code = 'premium_yearly';

update public.plans
set sort_order = 1,
    updated_at = now()
where code = 'premium_monthly'
  and (sort_order is null or sort_order < 1);
