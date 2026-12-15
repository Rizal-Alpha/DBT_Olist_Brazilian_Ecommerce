SELECT
  {{dbt_utils.generate_surrogate_key(['p.product_id'])}} product_sk,
  p.product_id,
--tidak boleh ada dua nama kolom yg sama
  p.product_category_name product_category_name_brazilian,
  coalesce(pt.product_category_name_english, p.product_category_name, 'uncategorized') product_category_name
FROM {{ref('stg_products')}} p
LEFT JOIN {{ref('stg_product_category_translation')}} pt ON p.product_category_name = pt.product_category_name