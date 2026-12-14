SELECT 
  lower(nullif(trim(product_category_name),'')) product_category_name,
	lower(nullif(trim(product_category_name_english),'')) product_category_name_english
FROM {{source('olistEcomm_raw', 'product_category_translation')}}