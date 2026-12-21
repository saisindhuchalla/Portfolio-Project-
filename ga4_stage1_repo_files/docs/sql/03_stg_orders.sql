-- 03_stg_orders.sql
-- One row per valid order. Order key = transaction_id + session.
--   * Repeats inside one session (same order fired twice) collapse to the first event.
--   * Order IDs reused in a different session are kept as separate orders.
-- Rejected purchases (no order ID or zero revenue) go to an audit table, not deleted silently.
CREATE OR REPLACE TABLE `ga4_project.stg_orders`
CLUSTER BY user_pseudo_id AS
SELECT * EXCEPT (rn)
FROM (
  SELECT
    CONCAT(transaction_id, '|', session_key) AS order_key,
    transaction_id, user_pseudo_id, session_key, ga_session_number,
    event_date, event_ts AS order_ts,
    purchase_revenue_usd AS revenue_usd,
    tax_usd, shipping_usd, refund_usd,
    total_item_quantity, unique_items,
    payment_type, shipping_tier, coupon,
    device_category, country,
    ROW_NUMBER() OVER (PARTITION BY transaction_id, session_key
                       ORDER BY event_ts) AS rn
  FROM `ga4_project.stg_events`
  WHERE event_name = 'purchase'
    AND transaction_id IS NOT NULL
    AND purchase_revenue_usd > 0
)
WHERE rn = 1;

CREATE OR REPLACE TABLE `ga4_project.audit_rejected_purchases` AS
SELECT event_date, event_ts, user_pseudo_id, session_key, device_category, country
FROM `ga4_project.stg_events`
WHERE event_name = 'purchase'
  AND (transaction_id IS NULL OR COALESCE(purchase_revenue_usd, 0) = 0);
