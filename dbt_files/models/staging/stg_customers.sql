SELECT 
  nullif(trim(customer_id),'') customer_id,
	nullif(trim(customer_unique_id),'') customer_unique_id,
	nullif(trim(customer_zip_code_prefix),'')  customer_zip_code_prefix,
	lower(nullif(trim(customer_city),'')) customer_city,
	upper(nullif(trim(customer_state),'')) customer_state
from {{source('olistEcomm_raw', 'customers')}}
	