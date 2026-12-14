SELECT 
  nullif(trim(review_id),'') review_id,
	nullif(trim(order_id),'') order_id,
	nullif(trim(review_score),'')::int review_score,
	nullif(trim(review_comment_title),'') review_comment_title,
	nullif(trim(review_comment_message),'') review_comment_message,
	nullif(trim(review_creation_date),'')::timestamp review_creation_date,
	nullif(trim(review_answer_timestamp),'')::timestamp review_answer_timestamp
  FROM {{source('olistEcomm_raw', 'reviews')}}