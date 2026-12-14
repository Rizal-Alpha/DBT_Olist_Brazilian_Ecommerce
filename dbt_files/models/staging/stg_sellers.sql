SELECT
  nullif(trim(seller_id),'') seller_id,
	nullif(trim(seller_zip_code_prefix),'') seller_zip_code_prefix,
	lower(nullif(trim(seller_city),'')) seller_city, 
	nullif(trim(seller_state),'') seller_state
FROM {{source('olistEcomm_raw', 'sellers')}}