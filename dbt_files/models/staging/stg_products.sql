SELECT
  nullif(trim(product_id),'') product_id,
	lower(nullif(trim(product_category_name),'')) product_category_name,
	nullif(trim(product_name_length),'')::int product_name_length,
	nullif(trim(product_description_length),'')::int product_description_length,
	nullif(trim(product_photos_qty),'')::int product_photos_qty,
	nullif(trim(product_weight_g),'')::int product_weight_g,
	nullif(trim(product_length_cm),'')::int product_length_cm, 
	nullif(trim(product_height_cm),'')::int product_height_cm,
	nullif(trim(product_width_cm),'')::int
FROM {{source('olistEcomm_raw','products')}}