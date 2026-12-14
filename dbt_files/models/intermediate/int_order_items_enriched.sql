--walau ini adalah level order_item, group by tetap dilakukan berdasar order_id karena 
--hanya untuk perbandingan logika case-when bukan untuk dijumlahkan, itu sebabnya payment 
--tidak bisa karena di tabelnya terhubung dengan level order_id sedangkan price 
--dan freight_value ada di tabel order_items sehingga price dan fv tadi kita 
--masukkan ke query utama
with order_items_shipping as (
  SELECT
    order_id,
    MIN(shipping_limit_date) as earliest_shipping_limit_date,
    MAX(shipping_limit_date) as latest_shipping_limit_date
  FROM {{ref('stg_order_items')}}
  GROUP BY order_id
)

--di tabel order_items, dapat diketahui data2 yg bisa diolah adalah price, freight_value
--stg_product (ada product_id), stg_seller (ada seller_id), shipping_limit_date 
--(karena hasil olahan terkait dgn tabel orders maka shipping_limit_date dilakukan 
--aggregasi di level GROUP BY order_id, baca lagi diatas) 
SELECT
  --identitas per tabel
  oi.order_id,
  oi.order_item_id,
  o.customer_id,
  c.customer_unique_id,
  oi.product_id,
  oi.seller_id,

  --data terkait penjual dan produk
  coalesce(pt.product_category_name_english, p.product_category_name, 'uncategorized') product_name,
  s.seller_city,
  s.seller_state,

  --nilai yg bisa diolah di level order_item
  oi.price::numeric item_price, 
  oi.freight_value::numeric item_freight_value,
  (oi.price::numeric + oi.freight_value::numeric) item_total_value,

  --data terkait waktu
  oi.shipping_limit_date,
  ois.earliest_shipping_limit_date,
  ois.latest_shipping_limit_date,
  o.orders_status,
  o.order_purchase_timestamp,
  o.order_approved_at,
  o.order_delivered_carrier_date,
  o.order_delivered_customer_date,
  o.order_estimated_delivery_date,
  CASE 
    WHEN o.order_delivered_carrier_date is null then 'not_shipped'
    WHEN o.order_delivered_carrier_date <= ois.earliest_shipping_limit_date then 'fully_on_time'
    WHEN o.order_delivered_carrier_date <= ois.latest_shipping_limit_date then 'partial_delay'
    ELSE 'late' END AS shipping_sla_status,
  CASE WHEN o.order_delivered_customer_date <= o.order_estimated_delivery_date THEN 'on_time' 
    ELSE 'late' END AS delivery_status
FROM {{ref('stg_order_items')}} oi 
LEFT JOIN order_items_shipping ois on oi.order_id = ois.order_id
LEFT JOIN {{ref('stg_orders')}} o  ON oi.order_id = o.order_id
LEFT JOIN {{ref('stg_products')}} p  ON oi.product_id = p.product_id
LEFT JOIN {{ref('stg_product_category_translation')}} pt ON  p.product_category_name = pt.product_category_name
LEFT JOIN {{ref('stg_sellers')}} s ON oi.seller_id = s.seller_id
LEFT JOIN {{ref('stg_customers')}} c ON o.customer_id = c.customer_id 



