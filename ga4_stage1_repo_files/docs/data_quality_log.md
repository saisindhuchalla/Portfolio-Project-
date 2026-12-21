# Data quality log (Stage 1)

Source: GA4 obfuscated ecommerce sample, 4,295,584 events, 2020-11-01 to 2021-01-31.

| # | Issue | Evidence | Decision |
|---|---|---|---|
| 1 | 4 fields 100% null: `user_id`, `device.advertising_id`, `device.vendor_id`, `app_info.id` (web-only stream) | null-rate profiling | Dropped from staging |
| 2 | `ecommerce.transaction_id` holds the placeholder `(not set)` on non-purchase events | about 741k rows | `NULLIF` to NULL, then fill from `event_params` |
| 3 | Mixed types inside `event_params` (`transaction_id`, `value`, `tax`, `session_engaged`) | string vs int counts | `COALESCE` and cast in staging |
| 4 | About 21% of events have an unknown source (`<Other>`, `(data deleted)`) | source/medium profile | Label "Unknown"; state as a limitation |
| 5 | Store's own domain appears as a referral source (8.5% of events) | source/medium profile | Label "Internal"; exclude from channel analysis |
| 6 | `entrances` is only 92% of the session count | 332,179 vs 360,129 | Sessions defined by `session_key` (`user_pseudo_id` + `ga_session_id`) |
| 7 | 450 purchase events with no order ID, no revenue and no `value` param | G1 query | Excluded from orders; kept in `audit_rejected_purchases` |
| 8 | 456 purchases have the order ID only in `event_params`, stored as an integer | param type counts | Recovered by `COALESCE` |
| 9 | 330 order IDs repeat: 315 are duplicate fires (same session, within an hour); 15 are reused IDs (different session, more than a day apart, different revenue) | H3 and H4 queries | Order key = `transaction_id` + `session_key`; 324 duplicate rows collapsed; 15 reused IDs kept as separate orders |
| 10 | Raw purchase-event revenue ($362,165) is above clean order revenue ($340,145) | G3 and orders table | Report clean revenue only |
| 11 | `item_brand` 92.7% null; `price_in_usd` and item revenue exist only on purchase items | items profiling (H2) | Don't use brand; item revenue analysis is purchase-only |
| 12 | 903 of 1,393 products appear under several categories; categories are path strings and include merchandising collections (Sale, New) | H1 query | Canonical category per product in `dim_products` (Stage 2) |
| 13 | `item_id` null on promotion events (87-89%) | H2 query | Expected; model promotions separately |
| 14 | 6 products have more than one name | H1 query | Use the most frequent name |
| 15 | 5,159 sessions have no `session_start` event in the window | 360,129 vs 354,970 | Likely sessions that began before 2020-11-01; noted, no action |
| 16 | About 148 users have more than one `first_visit` event | 257,462 events vs 257,314 users | Likely cookie resets; noted, no action |
| 17 | `debug_mode` is present on 86% of events and is unexplained | param profile | Not used as a filter |
| 18 | Free BigQuery sandbox expires partitions after 60 days, which emptied a table partitioned by event_date | V1 returned 0 rows | Clustering only; partition by date on a billed project |
