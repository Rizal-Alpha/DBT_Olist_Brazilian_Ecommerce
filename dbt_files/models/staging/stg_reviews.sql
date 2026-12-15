SELECT 
  nullif(trim(review_id::text),'') review_id,
	nullif(trim(order_id::text),'') order_id,
	nullif(trim(review_score::text),'')::int review_score,
	nullif(trim(review_comment_title::text),'') review_comment_title,
	nullif(trim(review_comment_message::text),'') review_comment_message,
	nullif(trim(review_creation_date::text),'')::timestamp review_creation_date,
	nullif(trim(review_answer_timestamp::text),'')::timestamp review_answer_timestamp
  FROM {{source('olistEcomm_raw', 'reviews')}}