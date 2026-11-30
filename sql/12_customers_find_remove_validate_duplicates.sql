-- find_duplicates
-- Purpose : find Customer_IDs that appear more than once in raw_customers
-- Result  : 4 duplicated IDs (CUST-001, CUST-002, CUST-021, CUST-036),
--           each appearing twice with identical values (8 rows in total) 
SELECT Customer_ID,COUNT (*) AS row_count FROM beauty_churn.raw_customers GROUP BY Customer_ID HAVING COUNT (*)>1;

-- remove_duplicates
-- Purpose : remove exact duplicate rows, keeping one row per Customer_ID
-- Input   : raw_customers (404 rows)
-- Output  : customers_step1 (400 rows)
CREATE OR REPLACE TABLE  beauty_churn.customers_step1 AS  SELECT DISTINCT * FROM beauty_churn.raw_customers;

-- validate_duplicates.sql
-- Purpose : confirm no duplicate Customer_IDs remain after removal
-- Input   : customers_step1
-- Result  : total_rows = 400, unique_customers = 400, duplicate_rows = 0
SELECT COUNT(*) AS total_rows,COUNT (DISTINCT Customer_ID) AS unique_customers FROM beauty_churn.customers_step1;
