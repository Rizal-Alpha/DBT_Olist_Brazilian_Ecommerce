--fact_orders => 1 baris = 1 order
select
    -- kunci (keys)
    {{ dbt_utils.generate_surrogate_key(['order_id']) }} as order_sk,
    {{ dbt_utils.generate_surrogate_key(['customer_id']) }} as customer_sk,

    -- penanda grain level order
    order_id,

    -- tanggal kejadian (untuk join ke dim_date)
    order_purchase_timestamp::date as order_purchase_date,
    order_approved_at::date as order_approved_date,
    order_delivered_carrier_date::date as order_delivered_carrier_date,
    order_delivered_customer_date::date as order_delivered_customer_date,
    order_estimated_delivery_date::date as order_estimated_delivery_date,

    -- metrik agregasi level order
    total_items,
    items_gross_total,
    total_payment_value,

    -- status pesanan (degenerate dimension)
    order_status
from {{ ref('int_orders_enriched') }}