-- 04_validation.sql
-- Stage 1 QA suite: every row should return PASS.
WITH checks AS (
  SELECT 'stg_events rows match source' AS check_name,
    (SELECT COUNT(*) FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`) AS expected,
    (SELECT COUNT(*) FROM `ga4_project.stg_events`) AS actual
  UNION ALL
  SELECT 'stg_items rows match source item count',
    (SELECT SUM(ARRAY_LENGTH(items)) FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`),
    (SELECT COUNT(*) FROM `ga4_project.stg_items`)
  UNION ALL
  SELECT 'no null user_pseudo_id', 0,
    (SELECT COUNTIF(user_pseudo_id IS NULL) FROM `ga4_project.stg_events`)
  UNION ALL
  SELECT 'no null session_key', 0,
    (SELECT COUNTIF(session_key IS NULL) FROM `ga4_project.stg_events`)
  UNION ALL
  SELECT 'distinct sessions = 360,129', 360129,
    (SELECT COUNT(DISTINCT session_key) FROM `ga4_project.stg_events`)
  UNION ALL
  SELECT 'order_key is unique in stg_orders', 0,
    (SELECT COUNT(*) - COUNT(DISTINCT order_key) FROM `ga4_project.stg_orders`)
  UNION ALL
  SELECT 'all orders have revenue > 0', 0,
    (SELECT COUNTIF(revenue_usd <= 0) FROM `ga4_project.stg_orders`)
  UNION ALL
  SELECT 'purchases = valid candidates + rejected',
    (SELECT COUNTIF(event_name = 'purchase') FROM `ga4_project.stg_events`),
    (SELECT COUNT(*) FROM `ga4_project.stg_events`
       WHERE event_name = 'purchase' AND transaction_id IS NOT NULL AND purchase_revenue_usd > 0)
    + (SELECT COUNT(*) FROM `ga4_project.audit_rejected_purchases`)
  UNION ALL
  SELECT 'scroll events = percent_scrolled values',
    (SELECT COUNTIF(event_name = 'scroll') FROM `ga4_project.stg_events`),
    (SELECT COUNTIF(percent_scrolled IS NOT NULL) FROM `ga4_project.stg_events`)
  UNION ALL
  SELECT 'search events = search_term values',
    (SELECT COUNTIF(event_name = 'view_search_results') FROM `ga4_project.stg_events`),
    (SELECT COUNTIF(search_term IS NOT NULL) FROM `ga4_project.stg_events`)
)
SELECT check_name, expected, actual,
       IF(expected = actual, 'PASS', 'FAIL') AS status
FROM checks;
