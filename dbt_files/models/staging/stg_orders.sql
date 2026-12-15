SELECT
  nullif(trim(order_id::text),'') order_id,
	nullif(trim(customer_id::text),'') customer_id,
	lower(nullif(trim(order_status::text),'')) order_status,
	nullif(trim(order_purchase_timestamp::text),'')::timestamp order_purchase_timestamp,
	nullif(trim(order_approved_at::text),'')::timestamp order_approved_at,
	nullif(trim(order_delivered_carrier_date::text),'')::timestamp order_delivered_carrier_date,
	nullif(trim(order_delivered_customer_date::text),'')::timestamp order_delivered_customer_date,
	nullif(trim(order_estimated_delivery_date::text),'')::timestamp order_estimated_delivery_date
FROM {{source('olistEcomm_raw', 'orders')}}