SELECT
  nullif(trim(order_item_id::text),'') order_item_id,
	nullif(trim(order_id::text), '') order_id,
	nullif(trim(product_id::text),'') product_id,
	nullif(trim(seller_id::text),'') seller_id,
	nullif(trim(shipping_limit_date::text), '')::timestamp shipping_limit_date,
	coalesce(nullif(trim(price::text),'')::numeric,0) price,
	coalesce(nullif(trim(freight_value::text), '')::numeric,0) freight_value
FROM {{source('olistEcomm_raw', 'order_items')}}