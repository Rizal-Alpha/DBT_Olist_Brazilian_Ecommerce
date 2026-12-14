SELECT
  nullif(trim(order_id),'') order_id,
	nullif(trim(payment_sequential),'')::int payment_sequential,
	nullif(trim(payment_type),'') payment_type,
	nullif(trim(payment_installments),'')::int payment_installments,
	coalesce(nullif(trim(payment_value),'')::numeric, 0) payment_value
FROM {{source('olistEcomm_raw', 'payments')}}