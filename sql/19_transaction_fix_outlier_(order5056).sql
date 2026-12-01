-- fix outlier in transaction table order 5056
-- Purpose : correct the outlier order ORD-5056 (CUST-367)
--           Qty 500 -> 1, Gross_Sales_USD 17000 -> 27, Net_Revenue_USD 17000 -> 20.25
-- Evidence: customers table shows CUST-367 with 1 order and
--           Total_Lifetime_Spend_USD = 20.25; PROD-05 retail price is 27 and the
--           existing Discount_USD (6.75) gives 27 - 6.75 = 20.25.
--           Discount_USD, COGS_USD and Profit_USD were already consistent.
-- Note    : is_outlier stays TRUE so the correction remains traceable.
-- Input   : transaction_step3 (983 rows)
-- Output  : transaction_step4 (983 rows)

CREATE OR REPLACE TABLE beauty_churn.transaction_step4 AS
SELECT * REPLACE (
  IF(Order_ID = 'ORD-5056', 1, Qty) AS Qty,
  IF(Order_ID = 'ORD-5056', 27, Gross_Sales_USD) AS Gross_Sales_USD,
  IF(Order_ID = 'ORD-5056', 20.25, Net_Revenue_USD) AS Net_Revenue_USD
)
FROM beauty_churn.transaction_step3;
