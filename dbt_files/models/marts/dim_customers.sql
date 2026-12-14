SELECT 
  {{dbt_utils.generate_surrogate_key(['customer_id'])}} customer_sk, 
  customer_id, 
  customer_unique_id,
  customer_city,
  customer_state
FROM {{ref('stg_customers')}}