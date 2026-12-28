# Tahap 1: Buat database baru, schema raw di postgre

```sql
create database if not exists dbt_assign25;
create schema if not exists raw;

--tahap raw, tetap masukkan seluruh kolom, walau ada yg nanti tidak dipakai
create table raw.customers(
    customer_id text,
    customer_unique_id text,
    customer_zip_code_prefix text,
    customer_city text,
    customer_state text
);

create table raw.orders(
    order_id text,
    customer_id text,
    order_status text,
    order_purchase_timestamp text,
    order_approved_at text,
    order_delivered_carrier_date text,
    order_delivered_customer_date text,
    order_estimated_delivery_date text
);

create table raw.order_items(
    order_id text,
    order_item_id text,
    product_id text,
    seller_id text,
    shipping_limit_date text,
    price text,
    freight_value text
);

create table raw.product_category_translation(
    product_category_name text,
    product_category_name_english text
);

create table raw.sellers(
    seller_id text,
    seller_zip_code_prefix text,
    seller_city text,
    seller_state text
);

create table raw.payments(
    order_id text,
    payment_sequential text,
    payment_type text,
    payment_installments text,
    payment_value text
);

create table raw.reviews(
    review_id text,
    order_id text,
    review_score text,
    review_comment_title text,
    review_comment_message text,
    review_creation_date text,
    review_answer_timestamp text
);

create table raw.products(
    product_id text,
    product_category_name text,
    product_name_length text,
    product_description_length text,
    product_photos_qty text,
    product_weight_g text,
    product_length_cm text,
    product_height_cm text,
    product_width_cm text
);
```

## Penyesuaian dataset sebelum import dan lakukan import setelahnya

Sebelum data source diimpor, ada perbaikan terkait encoding error (mojibake) atas notasi/huruf tertentu misal data source "olist_order_reviews_dataset.csv" maka kita adjust di pandas

```python
import csv
import re
import pandas as pd
import ftfy

# 1. Baca file mentah
df = pd.read_csv('olist_order_reviews_dataset.csv', engine='python')

def bersihkan_total(teks):
    #isinstance(teks, str) artinya: "Apakah isi dari teks adalah sebuah string (tulisan)?"
    #jika salah maka masukkan ke conversi dibawahnya, jika benar maka kembalikan/return apa adanya
    if not isinstance(teks, str):
        return teks
    # Perbaiki mojibake (ParabÃ©ns -> Parabéns)
    teks = ftfy.fix_text(teks)
    # Hapus tanda kutip ganda dan backslash yang merusak struktur CSV
    # backlash biasanya terjadi krna salah ketik user krna tombol dekat "enter",
    # atau krena data dari API format JSON yg belum dibersihkan atau user nakal (injection)
    # padahal di dunia komputer: kombinasi \" (backslash diikuti kutip) punya arti khusus:
    #"Jangan anggap tanda kutip ini sebagai penutup kolom, anggap saja sebagai bagian dari tulisan biasa!"
    #akibatnya yg akan masuk ke kolom yg bukan tempatnya
    teks = teks.replace('"', '').replace('\\', '')
    # Ganti SEMUA jenis enter, tab, dan karakter kontrol tersembunyi dengan spasi biasa
    teks = re.sub(r'[\r\n\t\x00-\x1f\x7f-\x9f\u2028\u2029]+', ' ', teks)
    return teks.strip()

# 2. Terapkan ke semua kolom yg berbasis teks (bertipe obejct, string),
# .columns   ambil nama kolom terkait dan simpan ke list
kolom_teks = df.select_dtypes(include=['object', 'string']).columns
for col in kolom_teks:
# disini, fungsi dipanggil dengan parameternya (teks) sudah dialihkan ke .apply()
    df[col] = df[col].apply(bersihkan_total)

# 3. Simpan ke file baru dengan nama berbeda agar tidak tertukar
df.to_csv(
    'olist_order_reviews_clean.csv',
    index=False,
    encoding='utf-8',
    quoting=csv.QUOTE_ALL
)

```

Saatnya "lakukan import" dengan cara klik kanan pada masing2 table raw dan pilih data source terkait (untuk table raw review pakai dataset yg telah diperbaiki: olist_order_reviews_clean.csv)

# Tahap 2: Persiapkan DBT

```bash
# ketik di terminal vs code
pip install dbt-postgres
dbt init dbt_files #ini nama folder tempat file DBT akan disimpan
```

#### isi jawaban dari dbt init:

BEST PRACTICE: sebenarnya harus pakai .env

- Database: dbt_assign25 (harus sama)
- host: host di neon
- port: 5432
- user: role di neon
- pass: (password di neon)
- dbname: dbt_assign25 (harus sama dengan database diatas tadi)
- schema: dbt_dev (Ini praktik terbaik: hasil uji coba masuk ke schema dbt_dev dulu, bukan langsung ke produksi. dbt_dev ini selain akan muncul menjadi nama schema di Postgres tapi juga muncul di file `profile.yml` di lokalmu).
- threads: 4

maka akan muncul file dan/atau folder generated otomatis seperti: analyses, macros, models, seeds, snapshots, tests dan lainnya

#### Di terminal, Masuk hingga ke folder path `dbt_files` lalu input ini:

```bash
cd dbt_files
dbt debug
#hasilnya harus:  All checks passed!.
```

# Tahap 3: dbt_utils, models, konfigurasi `dbt_project.yml`

- fungsi `dbt_utils` adalah kita bisa memanggil _macro_ untuk dapatkan 'surrogate_key'
- Buat file baru bernama `packages.yml` sejajar dengan `dbt_project.yml` isi dengan berikut:

```yaml
packages:
  - package: dbt-labs/dbt_utils
    version: 1.3.0
```

- lalu instal paket itu dengan run di terminal agar `dbt_utils` terpasang:

```bash
dbt deps
```

- lalu kita add folders di dalam _models_: staging (pembersihan ringan), intermediate (logika bisnis & join), marts (model kimball -- fact & dim)
- lalu kita tambahkan di dalam `dbt_project.yml` di bagian paling bawah `models` menjadi:

```yaml
models:
  dbt_files:
    staging:
      +materialized: view
    intermediate:
      +materialized: ephemeral
    marts:
      +materialized: table
```

# Tahap 4: Staging, Intermediate, Marts

#### 1. Staging:

- buat file baru di `staging` yaitu: `sources.yml`
  berisikan: ('raw' di sini sama dengan nama schema di database postgre: dbt_assign25)

```yaml
version: 2

sources:
  - name: olistEcomm_raw
    schema: raw
    tables:
      - name: customers
      - name: products
      - name: order_items
      - name: product_category_translation
      - name: orders
      - name: sellers
      - name: payments
      - name: reviews
```

- buat file baru dengan judul "stg\_[nama_datasetmu]" dari `products` `reviews` `payments` `sellers` `product_category_translation` `order_items` `orders` `customer` misal `stg_payments`
- ambil data dari schema: raw di postgre lalu bersihkan/reformat, karena sebelumnya semua kolom di schema: raw masih ber-type _text_ dengan cara isikan tipe data yg tepat di tiap nama tabel staging
- untuk kolom terkait dengan harga, diputuskan bahwa jika null atau kosong maka akan diganti 0
- selalu di staging di tegaskan kembali karena trim hanya menerima tipe text/varchar sehingga kita recast ke ::text kembali biar sejalan dengan hasil source raw

```sql
-- stg_customer.sql===================
SELECT
  nullif(trim(customer_id::text),'') customer_id,
	nullif(trim(customer_unique_id::text),'') customer_unique_id,
	nullif(trim(customer_zip_code_prefix::text),'')  customer_zip_code_prefix,
	lower(nullif(trim(customer_city::text),'')) customer_city,
	upper(nullif(trim(customer_state::text),'')) customer_state
from {{source('olistEcomm_raw', 'customers')}}

--stg_order_items.sql==================
SELECT
  nullif(trim(order_item_id::text),'') order_item_id,
	nullif(trim(order_id::text), '') order_id,
	nullif(trim(product_id::text),'') product_id,
	nullif(trim(seller_id::text),'') seller_id,
	nullif(trim(shipping_limit_date::text), '')::timestamp shipping_limit_date,
	coalesce(nullif(trim(price::text),'')::numeric,0) price,
	coalesce(nullif(trim(freight_value::text), '')::numeric,0) freight_value
FROM {{source('olistEcomm_raw', 'order_items')}}

-- stg_orders.sql======================
SELECT
  nullif(trim(order_id::text),'') order_id,
	nullif(trim(customer_id::text),'') customer_id,
	lower(nullif(trim(order_status::text),'')) order_status,
	nullif(trim(order_purchase_timestamp::text),'')::timestamp order_purchase_timestamp,
	nullif(trim(order_approved_at::text),'')::timestamp order_approved_at,
	nullif(trim(order_delivered_carrier_date::text),'')::timestamp order_delivered_carrier_date,
	nullif(trim(order_delivered_customer_date::text),'')::timestamp order_delivered_customer_date,
	nullif(trim(order_estimated_delivery_date::text),'')::timestamp order_estimated_delivery_date
FROM {{source('olistEcomm_raw', 'orders')}}

-- stg_payments.sql===================
SELECT
  nullif(trim(order_id::text),'') order_id,
	nullif(trim(payment_sequential::text),'')::int payment_sequential,
	nullif(trim(payment_type::text),'') payment_type,
	nullif(trim(payment_installments::text),'')::int payment_installments,
	coalesce(nullif(trim(payment_value::text),'')::numeric, 0) payment_value
FROM {{source('olistEcomm_raw', 'payments')}}

-- stg_product_category_translation.sql==============
SELECT
  lower(nullif(trim(product_category_name::text),'')) product_category_name,
	lower(nullif(trim(product_category_name_english::text),'')) product_category_name_english
FROM {{source('olistEcomm_raw', 'product_category_translation')}}

-- stg_products.sql==================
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

-- stg_reviews.sql====================
SELECT
  nullif(trim(review_id::text),'') review_id,
	nullif(trim(order_id::text),'') order_id,
	nullif(trim(review_score::text),'')::int review_score,
	nullif(trim(review_comment_title::text),'') review_comment_title,
	nullif(trim(review_comment_message::text),'') review_comment_message,
	nullif(trim(review_creation_date::text),'')::timestamp review_creation_date,
	nullif(trim(review_answer_timestamp::text),'')::timestamp review_answer_timestamp
  FROM {{source('olistEcomm_raw', 'reviews')}}

-- stg_sellers.sql====================
SELECT
  nullif(trim(seller_id::text),'') seller_id,
	nullif(trim(seller_zip_code_prefix::text),'') seller_zip_code_prefix,
	lower(nullif(trim(seller_city::text),'')) seller_city,
	nullif(trim(seller_state::text),'') seller_state
FROM {{source('olistEcomm_raw', 'sellers')}}
```

#### 2. Intermediate:

- intermediate ini tempat logika pengolahan lebih lanjut agar di mart lebih bersih tinggal pakai hasil darinya.
- Kita buat dua file yaitu: `int_order_items_enriched.sql` dan `int_orders_enriched.sql`

```sql
--int_orders_enriched.sql=====================

--Untuk kolom2 di intermediate yg ingin dibuat berdasarkan level orders ini
--cara liatnya bukan hanya di tabel orders, tapi segala tabel yg memiliki order_id.
--Terkait dgn tabel payments (hanya "payment_value" yg bisa karena tujuannya
--cuma buat aggregasi (dalam hal ini: SUM), tidak semua kolom,
--karena kalau dilihat di datanya, banyak payment_sequential, payment_type, payment_installment
--dari order_item_id yg berbeda memiliki order_id yg sama bisa berakibat fan-out,
--karenanya order_id di sini bukanlah PK dari tabel payments

with order_items_agg as (
  SELECT
    order_id,
    count(*) total_items,
    sum(price + freight_value) items_gross_total
  FROM {{ref('stg_order_items')}}
  GROUP BY order_id
),

payments_agg as (
  SELECT
    order_id,
    sum(payment_value) total_payment_value
  FROM {{ref('stg_payments')}}
  GROUP BY order_id
)

SELECT
  o.order_id,
  o.customer_id,
  c.customer_unique_id,
  o.order_status,
  o.order_purchase_timestamp,
  o.order_approved_at,
  o.order_delivered_carrier_date,
  o.delivered_customer_date,
  o.order_estimated_delivery_date,
  coalesce(oia.total_items,0) total_items,
  coalesce(oia.items_gross_total,0) items_gross_total,
  coalesce(pa.total_payment_value,0) total_payment_value
FROM {{ref('stg_orders')}} o
LEFT JOIN {{ref('stg_customers')}} c ON o.customer_id = c.customer_id
LEFT JOIN order_items_agg oia on o.order_id = oia.order_id
LEFT JOIN payments_agg pa on o.order_id = pa.order_id


--int_order_items_enriched.sql===================

--Di CTE ini, walau query utamanya adalah level order_item, group by-nya tetap dilakukan berdasar order_id karena
--hanya untuk perbandingan logika case-when (dari row hingga sekian mana yg max dan mana yg min)
--bukan untuk dijumlahkan (dan memang aneh klo dijumlahkan), itu sebabnya payment tidak bisa karena di tabelnya terhubung
--dengan level order_id sedangkan price dan freight_value ada di tabel order_items
--sehingga price dan fv tadi kita masukkan ke query utama
with order_items_shipping as (
  SELECT
    order_id,
    MIN(shipping_limit_date) as earliest_shipping_limit_date,
    MAX(shipping_limit_date) as latest_shipping_limit_date
  FROM {{ref('stg_order_items')}}
  GROUP BY order_id
)

--di tabel order_items, dapat diketahui data2 yg bisa diolah adalah price, freight_value
--stg_product (ada product_id), stg_seller (ada seller_id) ambil yg sekiranya penting buat perjelas analisis, shipping_limit_date
SELECT
  --identitas per tabel
  oi.order_id,
  oi.order_item_id,
  o.customer_id,
  c.customer_unique_id,
  oi.product_id,
  oi.seller_id,

  --data terkait penjual dan produk
  coalesce(pt.product_category_name_english, p.product_category_name, 'uncategorized') product_name,
  s.seller_city,
  s.seller_state,

  --nilai yg bisa diolah di level order_item
  oi.price::numeric item_price,
  oi.freight_value::numeric item_freight_value,
  (oi.price::numeric + oi.freight_value::numeric) item_total_value,

  --data terkait waktu: hanya untuk fitur perbandingan (walau ini mayoritas ada di level orders,
  --tapi karena waktu terkait oi dan ois telah diseragamkan ke level orders maka bisa dibandingkan)
  --ini tidak akan memicu fan-out mengapa? karena one (level orders) to many (order_items) hanya 1x join
  --yg bahaya tu misalnya Challenges(challenge_id)(one) disatukan ke View_Stats(challenge_id)(many)
  --lalu tanpa lakukan CTE, langsung digabungkan lagi ke Submission_Stats(challenge_id)(many)
  oi.shipping_limit_date,
  ois.earliest_shipping_limit_date,
  ois.latest_shipping_limit_date,
  o.order_status,
  o.order_purchase_timestamp,
  o.order_approved_at,
  o.order_delivered_carrier_date,
  o.order_delivered_customer_date,
  o.order_estimated_delivery_date,
  CASE
    WHEN o.order_delivered_carrier_date is null then 'not_shipped'
    WHEN o.order_delivered_carrier_date <= ois.earliest_shipping_limit_date then 'fully_on_time'
    WHEN o.order_delivered_carrier_date <= ois.latest_shipping_limit_date then 'partial_delay'
    ELSE 'late' END AS shipping_sla_status,
  CASE WHEN o.order_delivered_customer_date <= o.order_estimated_delivery_date THEN 'on_time'
    ELSE 'late' END AS delivery_status
FROM {{ref('stg_order_items')}} oi
LEFT JOIN order_items_shipping ois on oi.order_id = ois.order_id
LEFT JOIN {{ref('stg_orders')}} o  ON oi.order_id = o.order_id
LEFT JOIN {{ref('stg_products')}} p  ON oi.product_id = p.product_id
LEFT JOIN {{ref('stg_product_category_translation')}} pt ON  p.product_category_name = pt.product_category_name
LEFT JOIN {{ref('stg_sellers')}} s ON oi.seller_id = s.seller_id
LEFT JOIN {{ref('stg_customers')}} c ON o.customer_id = c.customer_id
```

#### 3. Marts:

Berikut adalah rujukan awal untuk relasi antar tabel berdasarkan kesamaan kolom/atribut
![Diagram inisial relasi antar tabel](diagram_olistEcomm.png)
Berikut adalah Bus Matrix untuk melihat hubungan antara tabel dimensi (pelaku dan object) dengan tabel fakta (kejadian/event). Di sini juga dapat dilihat bahwa 'confirmed dimension' atau jalur penghubung antar proses bisnis ada pada `dim_date` dan `dim_customers`
![Bus Matrix Kimball Model](bus_matrix_olistEcomm.jpg)

Tabel Dimension:

```sql
--dim_customers.sql======================
SELECT
  {{dbt_utils.generate_surrogate_key(['customer_id'])}} customer_sk,
  customer_id,
  customer_unique_id,
  customer_city,
  customer_state
FROM {{ref('stg_customers')}}



--dim_date.sql===========================
--materi baru: interval/buffer untuk fitur kalendar terpusat
--ketika ditulis '2019-01-01'::date + interval '1 year', hasilnya 2020-01-01
--Ketika ditulis '1 year - 1 day' di dalam interval PostgreSQL, artinya adalah durasi 1 tahun
--dikurangi 1 hari (misalnya dari 2019-01-01 ditambah interval '1 year - 1 day' menjadi 2019-12-31
--date_trunc harus tipe timestamp, klo tipe date, tidak bisa dioperasikan
--(date_trunc perlu timestamp untuk dipotong).
--setelahnya kita lakukan Konversi ::date di dim_date dilakukan karena tujuan dim_date adalah
--kalender harian (per hari), --bukan per detik/jam.

--CTE all_dates (Mengumpulkan Semua Tanggal):
--Mengambil 5 kolom tanggal berbeda dari tabel stg_orders (waktu beli, disetujui, dikirim ke kurir,
--sampai ke pelanggan, dan estimasi sampai), mengubahnya menjadi tipe tanggal saja (::date), dan
--menumpuknya ke bawah (UNION ALL) menjadi satu kolom dt.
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
--CTE bounds (Menentukan Batas Awal & Akhir Tahun):
--Mencari tanggal paling awal (min(dt)) dan paling akhir (max(dt)).
--date_trunc('year', min(dt)) membulatkan tanggal terawal ke 1 Januari di tahun tersebut.
--date_trunc('year', max(dt)) + interval '1 year - 1 day' membulatkan tanggal terakhir ke 31 Desember di tahun tersebut.
bounds as (
    select
        date_trunc('year', min(dt))::date as start_date,
        (date_trunc('year', max(dt)) + interval '1 year - 1 day')::date as end_date
    from all_dates
),
--CTE date_series (Membuat Deretan Tanggal Harian):
--Menggunakan fungsi generate_series untuk mengisi semua tanggal tanpa ada yang bolong (loncat) dari start_date
--sampai end_date dengan selisih 1 hari ('1 day'::interval).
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



--dim_products.sql=========================
SELECT
  {{dbt_utils.generate_surrogate_key(['p.product_id'])}} product_sk,
  p.product_id,
--tidak boleh ada dua nama kolom yg sama, misal sama2 'product_category_name'
  p.product_category_name product_category_name_brazilian,
--ambil versi english dulu, jika kosong ambil versi yg brazil, jika kosong ganti label dengan 'uncategorized'
  coalesce(pt.product_category_name_english, p.product_category_name, 'uncategorized') product_category_name
FROM {{ref('stg_products')}} p
LEFT JOIN {{ref('stg_product_category_translation')}} pt ON p.product_category_name = pt.product_category_name



--dim_sellers.sql==========================
SELECT
  {{dbt_utils.generate_surrogate_key(['seller_id'])}} seller_sk,
  seller_id,
  seller_city,
  seller_state
FROM {{ref('stg_sellers')}}
```

Tabel Fact:

```sql



--fact_orders.sql===========================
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




--fact_order_items.sql=====================
--fact_order_items => 1 baris = 1 order_item
SELECT
--kunci (keys)
--order_item_sk, agar tiap baris di tabel fact ini bisa diketahui sk uniknya dari perpaduan
--order dan order_item
  {{dbt_utils.generate_surrogate_key(['order_id', 'order_item_id'])}} order_item_sk,
  {{dbt_utils.generate_surrogate_key(['customer_id'])}} customer_sk,
  {{dbt_utils.generate_surrogate_key(['product_id'])}} product_sk,
  {{dbt_utils.generate_surrogate_key(['seller_id'])}} seller_sk,
--penanda grain level order_item
--contoh: Memeriksa item spesifik dalam pesanan: Misalnya ingin melihat detail item ke-1
--vs. item ke-2 di order_id = 'xx'
  order_id,
  order_item_id,
--tanggal kejadian (untuk join ke dim_date), klo order_items maka waktu terkait yaitu
--waktu pembelian, kapan estimasi tiba, kapan secara nyata tiba
  order_purchase_timestamp,
  order_delivered_customer_date,
  order_estimated_delivery_date,
--metrik transaksi
  item_price,
  item_freight_value,
  item_total_value,
--status kejadian (degenerate dimension)
  shipping_sla_status,
  delivery_status
FROM {{ref('int_order_items_enriched')}}




--fact_payments.sql=======================
--karena tidak memiliki PK dan memilki relasi dengan FK maka biar unik kita satukan dengan atribut lain
--sehingga surrogate_key yg dihasilkan akan merujuk kesitu
--fact_payments => 1 baris = 1 pembayaran (order_id + payment_sequential)
SELECT
--kunci (keys)
  {{dbt_utils.generate_surrogate_key(['p.order_id', 'p.payment_sequential'])}} payment_sk,
  {{dbt_utils.generate_surrogate_key(['o.customer_id'])}} customer_sk,
--penanda grain level payment
  p.order_id,
--tanggal kejadian (untuk join ke dim_date), kalo payment maka waktu yg relevan
--adalah saat membeli
  o.order_purchase_timestamp,
--ini adalah degenerate dimension
  p.payment_sequential,
  p.payment_installments,
--ini adalah metric
  p.payment_value
FROM {{ref('stg_payments')}} p
LEFT JOIN {{ref('stg_orders')}} o ON p.order_id = o.order_id




--fact_reviews.sql=======================
--fact_reviews => 1 baris = 1 review (order_id + review_id)
SELECT
  {{dbt_utils.generate_surrogate_key(['r.order_id', 'r.review_id'])}} review_sk,
--review itu terkait dengan customer_id dan ada di level orders
  {{dbt_utils.generate_surrogate_key(['o.customer_id'])}} customer_sk,
--penanda grain level review
  r.order_id,
  r.review_id,
--tanggal kejadian (untuk join ke dim_date)
  r.review_creation_date::date as review_creation_date,
  r.review_answer_timestamp::date as review_answer_date,
--metric
  r.review_score
FROM {{ref('stg_reviews')}} r
LEFT JOIN {{ref('stg_orders')}} o ON r.order_id = o.order_id
```

### Note: Degenerate Dimension

adalah kolom atribut dimensi (biasanya berupa kode, nomor transaksi, atau status) yang 'langsung disimpan' di dalam 'tabel fakta', tanpa dibuatkan tabel dimensi terpisah, hanya bertindak sebagai label atau identitas transaksi dan tidak punya banyak atribut deskriptif tambahan. Karena jika pun dibuatkan tabel dimensi terpisah, akan memboroskan JOIN tanpa nilai tambah.

Cara membedakannya:

1. Apakah kolom ini punya banyak informasi turunan/atribut (seperti kota, negara bagian, kategori, atau detail kalender)? Jika ya, lebih cocok masuk ke 'tabel dimensi'.
2. Apakah kolom ini hanya kode urutan, nomor dokumen/transaksi, atau status/label pendek milik baris transaksi itu? Jika ya, taruh saja langsung di 'tabel fakta' sebagai degenerate dimension agar skema tetap ringkas dan tidak berlebihan tabel

# Tahap 5: Menambahkan Validasi Otomatis (dbt test) & Dokumentasi

- Buat `marts.yml` dalam folder marts lalu isikan ini:

```yaml
version: 2
#ini memang harus berjarak spasi jangan dikasi dekat.
models:
  - name: dim_customers
    description: 'Dimensi pelanggan toko'
    columns:
      - name: customer_sk
        description: 'Surrogate key unik pelanggan'
        data_data_tests:
          - unique
          - not_null

  - name: dim_date
    description: 'Dimensi kalender terpusat'
    columns:
      - name: date_sk
        description: 'Surrogate key unik date'
        data_tests:
          - unique
          - not_null

  - name: dim_products
    description: 'Dimensi produk toko'
    columns:
      - name: product_sk
        description: 'Surrogate key unik produk'
        data_tests:
          - unique
          - not_null

  - name: dim_sellers
    description: 'Dimensi para sales'
    columns:
      - name: seller_sk
        description: 'Surrogate key unik para sales'
        data_tests:
          - unique
          - not_null

  - name: fact_order_items
    description: 'Tabel fakta item barang per pesanan'
    columns:
      - name: order_item_sk
        description: 'Surrogate key unik order_item'
        data_tests:
          - unique
          - not_null
      - name: customer_sk
        data_tests:
          - relationships:
              arguments:
                to: ref('dim_customers')
                field: customer_sk
      - name: product_sk
        data_tests:
          - relationships:
              arguments:
                to: ref('dim_products')
                field: product_sk
      - name: seller_sk
        data_tests:
          - relationships:
              arguments:
                to: ref('dim_sellers')
                field: seller_sk

  - name: fact_orders
    description: 'Tabel fakta per pesanan'
    columns:
      - name: order_sk
        description: 'Surrogate key unik pesanan'
        data_tests:
          - unique
          - not_null
      - name: customer_sk
        data_tests:
          - relationships:
              arguments:
                to: ref('dim_customers')
                field: customer_sk

  - name: fact_payments
    description: 'Tabel fakta per pembayaran'
    columns:
      - name: payment_sk
        description: 'Surrogate key unik pembayaran'
        data_tests:
          - unique
          - not_null
      - name: customer_sk
        data_tests:
          - relationships:
              arguments:
                to: ref('dim_customers')
                field: customer_sk

  - name: fact_reviews
    description: 'Tabel fakta review pelanggan'
    columns:
      - name: review_sk
        description: 'Surrogate key unik review'
        data_tests:
          - unique
          - not_null
      - name: customer_sk
        data_tests:
          - relationships:
              arguments:
                to: ref('dim_customers')
                field: customer_sk
```

#### Lakukan validasi:

- Untuk melakukan pengecekan misal cek salah tulis maka bisa jalankan di terminal (ctrl + backtick): `dbt run` dan `dbt test` lalu trace error yg terjadi di file terkait lalu perbaiki dan cek kembali
- Jika sudah yakin, atau ingin jalankan pengecekan menyeluruh maka di terminal: `dbt build`
- Jika berhasil PASS seluruhnya akan muncul status ini:
  ![gambar di terminal dbt build successfully PASS](dbt_success_pass.png)
- Maka akan terbentuk folder file DBT terkait di Postgre:
  ![gambar folder DBT di pgsql](mart_to_pgsql.png)

#### Lakukan dokumentasi (lineage graph)

- jalankan ini di terminal:

```bash
dbt docs generate
dbt docs serve
```

Jika berhasil, akan dialihkan ke localhost dashboard DBT terkait, tekan logo biru di sudut kanan bawah
![gambar lineage graph berhasil](lineage_graph.png)
