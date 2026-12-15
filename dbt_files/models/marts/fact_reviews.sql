--fact_reviews => 1 baris = 1 review (order_id + review_id) 
SELECT
  {{dbt_utils.generate_surrogate_key(['r.order_id', 'r.review_id'])}} review_sk,
--review itu terkait dengan customer_id dan ada di level orders
  {{dbt_utils.generate_surrogate_key(['o.customer_id'])}} customer_sk,
--penanda grain level review  
  r.order_id,
  r.review_id,
--tanggal kejadian (untuk join ke dim_date)
  r.review_creation_date::date as review_creation_date,
  r.review_answer_timestamp::date as review_answer_date,
--metric
  r.review_score
FROM {{ref('stg_reviews')}} r
LEFT JOIN {{ref('stg_orders')}} o ON r.order_id = o.order_id