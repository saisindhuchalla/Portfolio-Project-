-- 02_stg_items.sql
-- One row per product per event (UNNEST of the items array).
-- Notes: price and item revenue exist only on purchase items.
--        item_id is NULL on promotion events by design (they describe promotions, not products).
CREATE OR REPLACE TABLE `ga4_project.stg_items`
CLUSTER BY event_name, item_id AS
SELECT
  PARSE_DATE('%Y%m%d', e.event_date)           AS event_date,
  TIMESTAMP_MICROS(e.event_timestamp)          AS event_ts,
  e.event_name,
  e.user_pseudo_id,
  (SELECT value.int_value FROM UNNEST(e.event_params)
     WHERE key = 'ga_session_id')              AS ga_session_id,
  COALESCE(
    NULLIF(e.ecommerce.transaction_id, '(not set)'),
    (SELECT COALESCE(value.string_value, CAST(value.int_value AS STRING))
       FROM UNNEST(e.event_params) WHERE key = 'transaction_id')
  )                                            AS transaction_id,
  pos                                          AS item_position,
  NULLIF(i.item_id, '(not set)')               AS item_id,
  NULLIF(i.item_name, '(not set)')             AS item_name,
  NULLIF(i.item_brand, '(not set)')            AS item_brand,
  NULLIF(i.item_variant, '(not set)')          AS item_variant,
  NULLIF(i.item_category, '(not set)')         AS item_category,
  NULLIF(i.item_category2, '(not set)')        AS item_category2,
  NULLIF(i.item_category3, '(not set)')        AS item_category3,
  i.price_in_usd, i.quantity, i.item_revenue_in_usd,
  NULLIF(i.coupon, '(not set)')                AS coupon,
  NULLIF(i.item_list_name, '(not set)')        AS item_list_name,
  NULLIF(i.promotion_name, '(not set)')        AS promotion_name
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*` AS e,
  UNNEST(e.items) AS i WITH OFFSET AS pos
WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131';
