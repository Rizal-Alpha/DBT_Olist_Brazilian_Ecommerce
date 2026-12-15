/*
--kita pakai seluruh kolom waktu untuk dilihat dan diambil mana max dan min di dalamnya (ini sudah disatukan dalam 1 kolom per barisnya dengan union dengan nama 'dt').
--kita pakai 'Nested CTE' dimana CTE baru bisa jalan ketika berelasi 
--dgn CTE independent (all_dates)
--materi baru: interval/buffer untuk fitur kalendar terpusat
--ketika ditulis '2019-01-01'::date + interval '1 year', hasilnya 2020-01-01
--Ketika ditulis '1 year - 1 day' di dalam interval PostgreSQL, artinya adalah durasi 1 tahun --dikurangi 1 hari (misalnya dari 2019-01-01 ditambah interval '1 year - 1 day' menjadi 2019-12-31
--date_trunc harus tipe timestamp, klo tipe date, tidak bisa dioperasikan 
--(date_trunc perlu timestamp untuk dipotong).  
--Konversi ::date di dim_date dilakukan karena tujuan dim_date adalah kalender harian (per hari), --bukan per detik/jam.*/

with all_dates as (
    select order_purchase_timestamp::date as dt from {{ ref('stg_orders') }} where order_purchase_timestamp is not null
    union all
    select order_approved_at::date as dt from {{ ref('stg_orders') }} where order_approved_at is not null
    union all
    select order_delivered_carrier_date::date as dt from {{ ref('stg_orders') }} where order_delivered_carrier_date is not null
    union all
    select order_delivered_customer_date::date as dt from {{ ref('stg_orders') }} where order_delivered_customer_date is not null
    union all
    select order_estimated_delivery_date::date as dt from {{ ref('stg_orders') }} where order_estimated_delivery_date is not null
),

bounds as (
    select
        date_trunc('year', min(dt))::date as start_date,
        (date_trunc('year', max(dt)) + interval '1 year - 1 day')::date as end_date
    from all_dates
),

date_series as (
    select generate_series(
        (select start_date from bounds),
        (select end_date from bounds),
        '1 day'::interval
    )::date as date_day
)

select
    {{dbt_utils.generate_surrogate_key(['date_day'])}} date_sk,
    date_day,
    extract(year from date_day)::int as year,
    extract(month from date_day)::int as month_number,
    to_char(date_day, 'Month') as month_name,
    extract(day from date_day)::int as day_of_month,
    to_char(date_day, 'Day') as day_name,
    case
        when extract(isodow from date_day) in (6, 7) then true
        else false
    end as is_weekend
from date_series