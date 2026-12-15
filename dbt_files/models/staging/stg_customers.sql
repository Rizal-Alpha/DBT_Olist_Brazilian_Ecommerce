SELECT 
  nullif(trim(customer_id::text),'') customer_id,
	nullif(trim(customer_unique_id::text),'') customer_unique_id,
	nullif(trim(customer_zip_code_prefix::text),'')  customer_zip_code_prefix,
	lower(nullif(trim(customer_city::text),'')) customer_city,
	upper(nullif(trim(customer_state::text),'')) customer_state
from {{source('olistEcomm_raw', 'customers')}}
	