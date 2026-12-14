"""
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
    'olist_order_reviews_clean.csv',
    index=False,
    encoding='utf-8',
    quoting=csv.QUOTE_ALL
)

print("Selesai! Jumlah baris:", len(df))
"""


