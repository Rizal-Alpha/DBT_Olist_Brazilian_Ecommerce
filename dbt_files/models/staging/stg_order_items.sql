SELECT
  nullif(trim(order_item_id),'') order_item_id,
	nullif(trim(order_id), '') order_id,
	nullif(trim(product_id),'') product_id,
	nullif(trim(seller_id),'') seller_id,
	nullif(trim(shipping_limit_date), '')::timestamp shipping_limit_date,
	coalesce(nullif(trim(price),'')::numeric,0) price,
	coalesce(nullif(trim(freight_value), '')::numeric,0) freight_value
FROM {{source('olistEcomm_raw', 'order_items')}}