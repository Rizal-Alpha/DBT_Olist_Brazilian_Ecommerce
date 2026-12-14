SELECT
--kunci (keys)
  {{dbt_utils.generate_surrogate_key(['order_id', 'payment_sequential'])}} payment_sk,
  {{dbt_utils.generate_surrogate_key(['customer_id'])}} customer_sk,
--penanda grain level order_item
--contoh: Memeriksa item spesifik dalam pesanan: Misalnya ingin melihat detail item ke-1 vs. item ke-2 di order_id = 'xx'  
  order_id,
  order_item_id,
-- tanggal kejadian (untuk join ke dim_date)
  order_purchase_timestamp,
  order_delivered_customer_date,
  order_estimated_delivery_date,
--metrik transaksi
  total_items,
  items_gross_total,
  total_payment_value,
--status kejadian
  order_status
FROM {{ref('int_orders_enriched')}}