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
    if not isinstance(teks, str):
        return teks
    # Perbaiki mojibake (ParabÃ©ns -> Parabéns)
    teks = ftfy.fix_text(teks)
    # Hapus tanda kutip ganda dan backslash yang merusak struktur CSV
    teks = teks.replace('"', '').replace('\\', '')
    # Ganti SEMUA jenis enter, tab, dan karakter kontrol tersembunyi dengan spasi biasa
    teks = re.sub(r'[\r\n\t\x00-\x1f\x7f-\x9f\u2028\u2029]+', ' ', teks)
    return teks.strip()

# 2. Terapkan ke semua kolom teks
kolom_teks = df.select_dtypes(include=['object', 'string']).columns
for col in kolom_teks:
    df[col] = df[col].apply(bersihkan_total)

# 3. Simpan ke file baru dengan nama berbeda agar tidak tertukar
df.to_csv(
    'olist_reviews_final_v2.csv',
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

- Database: postgres
- host: ep-dry-cake-a1f2781s-pooler.ap-southeast-1.aws.neon.tech
- port: 5432
- user: neondb_owner
- pass: (password di neon)
- dbname: dbt_assign25 (harus sama dengan database diatas tadi)
- schema: dbt_dev (Ini praktik terbaik: hasil uji coba masuk ke schema dbt_dev dulu, bukan langsung ke produksi).
- threads: 4

#### Masuk hingga ke folder path dbt_files

```bash
cd dbt_files
dbt debug
#hasilnya harus:  All checks passed!.
```

# Tahap 3: dbt_utils (berguna untuk surrogate key), tiga folder dalam models, konfigurasi folder tersebut dalam `dbt_project.yml`

- Untuk `dbt_utils` dengannya kita bisa memanggil _macro_ untuk surrogate_key
  buat file `packages.yml` sejajar dengan `dbt_project.yml` isi dengan berikut:

```yaml
packages:
  - package: dbt-labs/dbt_utils
    version: 1.3.0
```

- lalu instal paket itu dengan run di terminal agar `dbt_utils` terpasang:

```bash
dbt deps
```

- lalu kita add folder di dalam _models_: staging (pembersihan ringan), intermediate (logika bisnis & join), marts (model kimball -- fact & dim)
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

# Tahap 4:

#### 1. Staging:

- buat file baru di `staging` yaitu: `sources.yml` berisikan: ('raw' di sini sama dengan nama schema di database postgre: dbt_assign25)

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

- buat file baru dengan judul "stg_nama_datasetmu" dari `products` `reviews` `payments` `sellers` `product_category_translation` `order_items` `orders` `customer` misal `stg_payments`
- ambil data dari schema: raw di postgre lalu bersihkan/reformat, karena sebelumnya semua kolom di schema: raw masih ber-type _text_ dengan cara isikan tipe data yg tepat di tiap nama tabel staging
- untuk kolom terkait dengan harga, diputuskan bahwa jika null atau kosong maka akan diganti 0

```sql
-- stg_customer.sql
SELECT
  nullif(trim(customer_id),'') customer_id,
	nullif(trim(customer_unique_id),'') customer_unique_id,
	nullif(trim(customer_zip_code_prefix),'')  customer_zip_code_prefix,
	lower(nullif(trim(customer_city),'')) customer_city,
	upper(nullif(trim(customer_state),'')) customer_state
from {{source('olistEcomm_raw', 'customers')}}

--stg_order_items.sql
SELECT
  nullif(trim(order_id), '') order_id,
	nullif(trim(order_item_id),'') order_item_id,
	nullif(trim(product_id),'') product_id,
	nullif(trim(seller_id),'') seller_id,
	nullif(trim(shipping_limit_date), '')::timestamp shipping_limit_date,
	coalesce(nullif(trim(price),'')::numeric,0) price,
	coalesce(nullif(trim(freight_value), '')::numeric,0) freight_value
FROM {{source('olistEcomm_raw', 'order_items')}}

-- stg_orders.sql
SELECT
  nullif(trim(order_id),'') order_id,
	nullif(trim(customer_id),'') customer_id,
	lower(nullif(trim(order_status),'')) order_status,
	nullif(trim(order_purchase_timestamp),'')::timestamp order_purchase_timestamp,
	nullif(trim(order_approved_at),'')::timestamp order_approved_at,
	nullif(trim(order_delivered_carrier_date),'')::timestamp order_delivered_carrier_date,
	nullif(trim(order_delivered_customer_date),'')::timestamp order_delivered_customer_date,
	nullif(trim(order_estimated_delivery_date),'')::timestamp order_estimated_delivery_date
FROM {{source('olistEcomm_raw', 'orders')}}

-- stg_payments.sql
SELECT
  nullif(trim(order_id),'') order_id,
	nullif(trim(payment_sequential),'')::int payment_sequential,
	nullif(trim(payment_type),'') payment_type,
	nullif(trim(payment_installments),'')::int payment_installments,
	coalesce(nullif(trim(payment_value),'')::numeric, 0) payment_value
FROM {{source('olistEcomm_raw', 'payments')}}

-- stg_product_category_translation.sql
SELECT
  lower(nullif(trim(product_category_name),'')) product_category_name,
	lower(nullif(trim(product_category_name_english),'')) product_category_name_english
FROM {{source('olistEcomm_raw', 'product_category_translation')}}

-- stg_products.sql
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

-- stg_reviews.sql
SELECT
  nullif(trim(review_id),'') review_id,
	nullif(trim(order_id),'') order_id,
	nullif(trim(review_score),'')::int review_score,
	nullif(trim(review_comment_title),'') review_comment_title,
	nullif(trim(review_comment_message),'') review_comment_message,
	nullif(trim(review_creation_date),'')::timestamp review_creation_date,
	nullif(trim(review_answer_timestamp),'')::timestamp review_answer_timestamp
  FROM {{source('olistEcomm_raw', 'reviews')}}

-- stg_sellers.sql
SELECT
  nullif(trim(seller_id),'') seller_id,
	nullif(trim(seller_zip_code_prefix),'') seller_zip_code_prefix,
	lower(nullif(trim(seller_city),'')) seller_city,
	nullif(trim(seller_state),'') seller_state
FROM {{source('olistEcomm_raw', 'sellers')}}
```

#### 2. Intermediate:

- intermediate ini tempat logika pengolahan lebih lanjut agar di mart lebih bersih tinggal pakai hasil darinya.
- Kita buat dua file yaitu: int_order_items_enriched.sql dan int_payments_enriched.sql tapi untuk fact_reviews tidak perlu dibuat karena sudah bisa ditarik dari int_order_items_enriched

```sql
--int_orders_enriched.sql

--Untuk kolom2 di intermediate yg ingin dibuat berdasarkan level orders ini
--cara liatnya bukan hanya di tabel orders, tapi segala tabel yg memiliki order_id.
--Terkait dgn tabel payments (hanya agg (payments) yg bisa karena tujuannya
--cuma buat aggregasi (dalam hal ini: SUM), tidak semua kolom,
--karena kalau dilihat di datanya, banyak payment_sequential, payment_type, payment_installment
--dari order_item_id yg berbeda memiliki order_id yg sama, karenanya order_id di sini bukanlah PK
--dari tabel payments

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


--int_order_items_enriched.sql

--walau ini adalah level order_item, group by tetap dilakukan berdasar order_id karena
--hanya untuk perbandingan logika case-when bukan untuk dijumlahkan, itu sebabnya payment
--tidak bisa karena di tabelnya terhubung dengan level order_id sedangkan price
--dan freight_value ada di tabel order_items sehingga price dan fv tadi kita
--masukkan ke query utama
with order_items_shipping as (
  SELECT
    order_id,
    MIN(shipping_limit_date) as earliest_shipping_limit_date,
    MAX(shipping_limit_date) as latest_shipping_limit_date
  FROM {{ref('stg_order_items')}}
  GROUP BY order_id
)

--di tabel order_items, dapat diketahui data2 yg bisa diolah adalah price, freight_value
--stg_product (ada product_id), stg_seller (ada seller_id), shipping_limit_date
--(karena hasil olahan terkait dgn tabel orders maka shipping_limit_date dilakukan
--aggregasi di level GROUP BY order_id, baca lagi diatas)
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

  --data terkait waktu
  oi.shipping_limit_date,
  ois.earliest_shipping_limit_date,
  ois.latest_shipping_limit_date,
  o.orders_status,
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

```sql

```
