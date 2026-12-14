SELECT
  {{dbt_utils.generate_surrogate_key(['order_id', 'payment_sequential'])}} payment_sk,
  order_id,
  payment_type,
  --payment_sequential ini masuk ke fact, krna mencatat urutan dari order_id yg sama misal order_id: ORD-999 pembayaran ke-1, pembayaran ke-2, pembayaran ke-3
  --payment_type tetap di dim, karna berupa kategori dan bisa untuk mengelompokan GROUP BY antara dim_payment -- fact nantinya
  --payment_installment  ini masuk ke fact, karna bisa dianalisis, misal ada berapa yg angka 1: full; 6: cicilan 6 bulan dst..
FROM {{ref('stg_payments')}}
  
