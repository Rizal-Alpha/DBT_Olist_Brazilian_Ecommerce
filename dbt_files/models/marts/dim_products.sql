SELECT
  {{dbt_utils.generate_surrogate_key(['p.product_id'])}} product_sk,
  p.product_id,
  p.product_category_name_brazilian,
  coalesce(pt.product_category_name_english, p.product_category_name, 'uncategorized') product_category_name,
FROM {{ref('stg_products')}} p
LEFT JOIN {{ref('stg_product_category_translation')}} pt