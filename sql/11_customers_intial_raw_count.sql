-- customers_raw_count
-- Purpose : check the initial row count of raw_customers before cleaning
-- Result  : total_rows = 404, unique_customers = 400 (4 duplicate rows)

SELECT COUNT (*) AS row_count FROM beauty_churn.raw_customers;
