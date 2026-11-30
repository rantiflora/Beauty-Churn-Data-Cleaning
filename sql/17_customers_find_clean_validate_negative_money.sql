-- Purpose : find negative values in the two money columns
-- Input   : customers_step5 (400 rows)
-- Result  : 2 rows (CUST-006, CUST-051)

SELECT Customer_ID, Customer_Status, 'Total_Lifetime_Spend_USD' AS column_name,
       Total_Lifetime_Spend_USD AS value
FROM beauty_churn.customers_step5
WHERE Total_Lifetime_Spend_USD < 0
UNION ALL
SELECT Customer_ID, Customer_Status, 'Revenue_Lost_or_At_Risk_USD',
       Revenue_Lost_or_At_Risk_USD
FROM beauty_churn.customers_step5
WHERE Revenue_Lost_or_At_Risk_USD < 0
ORDER BY Customer_ID;

--clean_negative_money
-- Purpose : fix negative money values
--           CUST-051 Total_Lifetime_Spend_USD: -120.0 -> 225.90 (sum of its 5 transactions)
--           CUST-006 Revenue_Lost_or_At_Risk_USD: -450.0 -> 0 (Active customer)
-- Input   : customers_step5 (400 rows)
-- Output  : customers_step6 (400 rows)

CREATE OR REPLACE TABLE beauty_churn.customers_step6 AS
SELECT * REPLACE (
  CASE
    WHEN Customer_ID = 'CUST-051' THEN 225.90
    ELSE Total_Lifetime_Spend_USD
  END AS Total_Lifetime_Spend_USD,
  CASE
    WHEN Customer_ID = 'CUST-006' THEN 0
    ELSE Revenue_Lost_or_At_Risk_USD
  END AS Revenue_Lost_or_At_Risk_USD
)
FROM beauty_churn.customers_step5;

-- validate_negative_money
-- Purpose : confirm no negative money values remain and the 2 fixes are in place
-- Input   : customers_step6

SELECT
  COUNTIF(Total_Lifetime_Spend_USD < 0) AS negative_spend,
  COUNTIF(Revenue_Lost_or_At_Risk_USD < 0) AS negative_revenue_lost,
  MAX(IF(Customer_ID = 'CUST-051', Total_Lifetime_Spend_USD, NULL)) AS cust_051_spend,
  MAX(IF(Customer_ID = 'CUST-006', Revenue_Lost_or_At_Risk_USD, NULL)) AS cust_006_revenue_lost,
  COUNT(*) AS total_rows
FROM beauty_churn.customers_step6;
