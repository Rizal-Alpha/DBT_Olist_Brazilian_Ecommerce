SELECT
  nullif(trim(product_id::text),'') product_id,
	lower(nullif(trim(product_category_name::text),'')) product_category_name,
	nullif(trim(product_name_length::text),'')::int product_name_length,
	nullif(trim(product_description_length::text),'')::int product_description_length,
	nullif(trim(product_photos_qty::text),'')::int product_photos_qty,
	nullif(trim(product_weight_g::text),'')::int product_weight_g,
	nullif(trim(product_length_cm::text),'')::int product_length_cm, 
	nullif(trim(product_height_cm::text),'')::int product_height_cm,
	nullif(trim(product_width_cm::text),'')::int
FROM {{source('olistEcomm_raw','products')}}