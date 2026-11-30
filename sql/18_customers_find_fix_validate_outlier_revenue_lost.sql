-- Purpose : check how Revenue_Lost relates to Avg_Order_Value per status
-- Input   : customers_step6

SELECT
  Customer_ID,
  Customer_Status,
  Total_Orders,
  Avg_Order_Value_USD,
  Total_Lifetime_Spend_USD,
  Revenue_Lost_or_At_Risk_USD,
  ROUND(Revenue_Lost_or_At_Risk_USD / Avg_Order_Value_USD, 1) AS multiple_of_aov
FROM beauty_churn.customers_step6
WHERE Revenue_Lost_or_At_Risk_USD > 10 * Avg_Order_Value_USD
ORDER BY Customer_ID;

-- clean_outlier_revenue_lost
-- Purpose : set the outlier Revenue_Lost_or_At_Risk_USD to NULL and add a flag
--           column that records what was changed
--           CUST-023: 99999.0 -> NULL (flag keeps the original value)
-- Input   : customers_step6 (400 rows, 19 columns)
-- Output  : customers_step7 (400 rows, 20 columns)

CREATE OR REPLACE TABLE beauty_churn.customers_step7 AS
SELECT * REPLACE (
  IF(Customer_ID = 'CUST-023', NULL, Revenue_Lost_or_At_Risk_USD) AS Revenue_Lost_or_At_Risk_USD
),
  IF(Customer_ID = 'CUST-023', 'Outlier removed (original 99999)', 'OK') AS Data_Quality_Flag
FROM beauty_churn.customers_step6;

-- Purpose : summary check after outlier cleaning
-- Input   : customers_step7
--
SELECT
  Customer_ID,
  First_Product_ID,
  First_Product_Bought,
  IFNULL(CAST(Revenue_Lost_or_At_Risk_USD AS STRING), 'NULL') AS Revenue_Lost_or_At_Risk_USD,
  Data_Quality_Flag
FROM beauty_churn.customers_step7
WHERE Revenue_Lost_or_At_Risk_USD IS NULL
   OR Data_Quality_Flag != 'OK'
ORDER BY Customer_ID;
