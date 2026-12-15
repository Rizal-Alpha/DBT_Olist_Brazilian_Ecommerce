SELECT
  nullif(trim(order_id::text),'') order_id,
	nullif(trim(payment_sequential::text),'')::int payment_sequential,
	nullif(trim(payment_type::text),'') payment_type,
	nullif(trim(payment_installments::text),'')::int payment_installments,
	coalesce(nullif(trim(payment_value::text),'')::numeric, 0) payment_value
FROM {{source('olistEcomm_raw', 'payments')}}