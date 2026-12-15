--fact_payments => 1 baris = 1 pembayaran (order_id + payment_sequential)

SELECT
--kunci (keys)
  {{dbt_utils.generate_surrogate_key(['p.order_id', 'p.payment_sequential'])}} payment_sk,
  {{dbt_utils.generate_surrogate_key(['o.customer_id'])}} customer_sk,
--penanda grain level payment
  p.order_id,
--tanggal kejadian (untuk join ke dim_date), kalo payment maka waktu yg relevan 
--adalah saat membeli
  o.order_purchase_timestamp,
--ini adalah degenerate dimension
  p.payment_sequential,
  p.payment_installments,
--ini adalah metric
  p.payment_value  
FROM {{ref('stg_payments')}} p
LEFT JOIN {{ref('stg_orders')}} o ON p.order_id = o.order_id