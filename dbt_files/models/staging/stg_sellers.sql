SELECT
  nullif(trim(seller_id::text),'') seller_id,
	nullif(trim(seller_zip_code_prefix::text),'') seller_zip_code_prefix,
	lower(nullif(trim(seller_city::text),'')) seller_city, 
	nullif(trim(seller_state::text),'') seller_state
FROM {{source('olistEcomm_raw', 'sellers')}}