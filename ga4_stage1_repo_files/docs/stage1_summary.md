# Stage 1 summary: ingest, profile, stage

## Dataset
GA4 obfuscated ecommerce sample (Google Merchandise Store): 4,295,584 events, 270,154 users, 360,129 sessions, 92 days.

## Tables built
| Table | Grain | Rows |
|---|---|---|
| `stg_events` | one row per event | 4,295,584 |
| `stg_items` | one row per product per event | 3,982,732 (1,393 products) |
| `stg_orders` | one row per valid order | 4,918 |
| `audit_rejected_purchases` | rejected purchase events | 450 |

## Headline numbers
- Clean revenue: $340,145 across 4,918 orders (average order value $69.16)
- Raw purchase events overstated revenue: $362,165, which is 5,692 events including duplicates and invalid rows
- Preliminary funnel by users: view_item 61,252, add_to_cart 12,545, begin_checkout 9,715, add_shipping_info 9,714, add_payment_info 5,751, purchase 4,419 (counted from raw events, before the order rules)

## Validation
10 of 10 checks pass (`sql/04_validation.sql`).
