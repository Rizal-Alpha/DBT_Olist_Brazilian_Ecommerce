--Untuk kolom2 di intermediate yg ingin dibuat berdasarkan level orders ini 
--cara liatnya bukan hanya di tabel orders, tapi segala tabel yg memiliki order_id. 
--Terkait dgn tabel payments (hanya agg (payments) yg bisa karena tujuannya 
--cuma buat aggregasi (dalam hal ini: SUM), tidak semua kolom, 
--karena kalau dilihat di datanya, banyak payment_sequential, payment_type, payment_installment 
--dari order_item_id yg berbeda memiliki order_id yg sama, karenanya order_id di sini bukanlah PK
--dari tabel payments 

with order_items_agg as (
  SELECT 
    order_id,
    count(*) total_items,
    sum(price + freight_value) items_gross_total
  FROM {{ref('stg_order_items')}}
  GROUP BY order_id
),

payments_agg as (
  SELECT
    order_id,
    sum(payment_value) total_payment_value
  FROM {{ref('stg_payments')}}
  GROUP BY order_id
)

SELECT 
  o.order_id,
  o.customer_id,
  c.customer_unique_id,
  o.order_status,
  o.order_purchase_timestamp,
  o.order_approved_at,
  o.order_delivered_carrier_date,
  o.order_delivered_customer_date,
  o.order_estimated_delivery_date,
  coalesce(oia.total_items,0) total_items,
  coalesce(oia.items_gross_total,0) items_gross_total,
  coalesce(pa.total_payment_value,0) total_payment_value
FROM {{ref('stg_orders')}} o
LEFT JOIN {{ref('stg_customers')}} c ON o.customer_id = c.customer_id
LEFT JOIN order_items_agg oia on o.order_id = oia.order_id
LEFT JOIN payments_agg pa on o.order_id = pa.order_id
  