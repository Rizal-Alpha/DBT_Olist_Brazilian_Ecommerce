SELECT
  {{dbt_utils.generate_surrogate_key(['seller_id'])}} seller_sk,
  seller_id,
  seller_city,
  seller_state
FROM {{ref('stg_sellers')}}