SELECT
  nullif(trim(order_id),'') order_id,
	nullif(trim(customer_id),'') customer_id,
	lower(nullif(trim(order_status),'')) order_status,
	nullif(trim(order_purchase_timestamp),'')::timestamp order_purchase_timestamp,
	nullif(trim(order_approved_at),'')::timestamp order_approved_at,
	nullif(trim(order_delivered_carrier_date),'')::timestamp order_delivered_carrier_date,
	nullif(trim(order_delivered_customer_date),'')::timestamp order_delivered_customer_date,
	nullif(trim(order_estimated_delivery_date),'')::timestamp order_estimated_delivery_date
FROM {{source('olistEcomm_raw', 'orders')}}