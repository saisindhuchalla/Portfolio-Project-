-- 01_stg_events.sql
-- One row per GA4 event, nested fields flattened, placeholders cleaned.
-- Source: bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_* (2020-11-01 to 2021-01-31)
-- Note: clustered but NOT partitioned. The free BigQuery sandbox expires partitions after
--       60 days, which silently emptied a date-partitioned version of this table.
--       On a billed project, add: PARTITION BY event_date
CREATE OR REPLACE TABLE `ga4_project.stg_events`
CLUSTER BY event_name, user_pseudo_id AS
WITH base AS (
  SELECT
    PARSE_DATE('%Y%m%d', event_date)                 AS event_date,
    TIMESTAMP_MICROS(event_timestamp)                AS event_ts,
    event_name,
    user_pseudo_id,
    TIMESTAMP_MICROS(user_first_touch_timestamp)     AS user_first_touch_ts,
    -- session keys
    (SELECT value.int_value FROM UNNEST(event_params) WHERE key='ga_session_id')      AS ga_session_id,
    (SELECT value.int_value FROM UNNEST(event_params) WHERE key='ga_session_number')  AS ga_session_number,
    -- page / engagement params
    (SELECT value.string_value FROM UNNEST(event_params) WHERE key='page_location')   AS page_location,
    (SELECT value.string_value FROM UNNEST(event_params) WHERE key='page_title')      AS page_title,
    (SELECT value.string_value FROM UNNEST(event_params) WHERE key='page_referrer')   AS page_referrer,
    (SELECT value.int_value    FROM UNNEST(event_params) WHERE key='engagement_time_msec') AS engagement_time_msec,
    (SELECT value.int_value    FROM UNNEST(event_params) WHERE key='percent_scrolled')     AS percent_scrolled,
    (SELECT value.int_value    FROM UNNEST(event_params) WHERE key='entrances')            AS entrances,
    (SELECT COALESCE(value.string_value, CAST(value.int_value AS STRING))
       FROM UNNEST(event_params) WHERE key='session_engaged')                          AS session_engaged_raw,
    -- event-level (session) attribution params
    (SELECT value.string_value FROM UNNEST(event_params) WHERE key='source')          AS evt_source,
    (SELECT value.string_value FROM UNNEST(event_params) WHERE key='medium')          AS evt_medium,
    (SELECT value.string_value FROM UNNEST(event_params) WHERE key='campaign')        AS evt_campaign,
    (SELECT value.string_value FROM UNNEST(event_params) WHERE key='term')            AS evt_term,
    EXISTS(SELECT 1 FROM UNNEST(event_params) WHERE key='gclid')                      AS has_gclid,
    (SELECT value.string_value FROM UNNEST(event_params) WHERE key='search_term')     AS search_term,
    -- purchase params (mixed types: cast to one type)
    (SELECT COALESCE(value.string_value, CAST(value.int_value AS STRING))
       FROM UNNEST(event_params) WHERE key='transaction_id')                          AS txn_id_param,
    (SELECT COALESCE(value.double_value, CAST(value.int_value AS FLOAT64))
       FROM UNNEST(event_params) WHERE key='value')                                   AS order_value,
    (SELECT COALESCE(value.double_value, CAST(value.int_value AS FLOAT64))
       FROM UNNEST(event_params) WHERE key='tax')                                     AS order_tax,
    (SELECT value.string_value FROM UNNEST(event_params) WHERE key='payment_type')    AS payment_type,
    (SELECT value.string_value FROM UNNEST(event_params) WHERE key='shipping_tier')   AS shipping_tier,
    (SELECT value.string_value FROM UNNEST(event_params) WHERE key='coupon')          AS coupon,
    (SELECT value.string_value FROM UNNEST(event_params) WHERE key='promotion_name')  AS promotion_name,
    -- device and geo
    device.category AS device_category,
    device.operating_system AS operating_system,
    device.web_info.browser AS browser,
    device.language AS device_language,
    geo.country AS country, geo.region AS region, geo.city AS city,
    -- first-touch source (user level)
    traffic_source.source AS ft_source,
    traffic_source.medium AS ft_medium,
    traffic_source.name   AS ft_campaign,
    -- ecommerce
    NULLIF(ecommerce.transaction_id, '(not set)') AS txn_id_ecom,
    ecommerce.purchase_revenue_in_usd AS purchase_revenue_usd,
    ecommerce.tax_value_in_usd        AS tax_usd,
    ecommerce.shipping_value_in_usd   AS shipping_usd,
    ecommerce.refund_value_in_usd     AS refund_usd,
    ecommerce.total_item_quantity     AS total_item_quantity,
    ecommerce.unique_items            AS unique_items,
    ARRAY_LENGTH(items)               AS item_count
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
)
SELECT
  * EXCEPT (session_engaged_raw, txn_id_param, txn_id_ecom),
  CONCAT(user_pseudo_id, '-', CAST(ga_session_id AS STRING))  AS session_key,
  SAFE_CAST(session_engaged_raw AS INT64)                     AS session_engaged,
  COALESCE(txn_id_ecom, txn_id_param)                         AS transaction_id
FROM base;
