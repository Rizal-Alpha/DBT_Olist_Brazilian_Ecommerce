--fact_order_items => 1 baris = 1 order_item

SELECT
--kunci (keys)
--order_item_sk, agar tiap baris di tabel fact ini bisa diketahui sk uniknya dari perpaduan
--order dan order_item
  {{dbt_utils.generate_surrogate_key(['order_id', 'order_item_id'])}} order_item_sk,
  {{dbt_utils.generate_surrogate_key(['customer_id'])}} customer_sk,
  {{dbt_utils.generate_surrogate_key(['product_id'])}} product_sk,
  {{dbt_utils.generate_surrogate_key(['seller_id'])}} seller_sk,
--penanda grain level order_item
--contoh: Memeriksa item spesifik dalam pesanan: Misalnya ingin melihat detail item ke-1 
--vs. item ke-2 di order_id = 'xx'  
  order_id,
  order_item_id,
--tanggal kejadian (untuk join ke dim_date), klo order_items maka waktu terkait yaitu 
--waktu pembelian, kapan estimasi tiba, kapan secara nyata tiba
  order_purchase_timestamp,
  order_delivered_customer_date,
  order_estimated_delivery_date,
--metrik transaksi
  item_price,
  item_freight_value,
  item_total_value,
--status kejadian (degenerate dimension)
  shipping_sla_status,
  delivery_status
FROM {{ref('int_order_items_enriched')}}