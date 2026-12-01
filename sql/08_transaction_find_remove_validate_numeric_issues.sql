-- Find numeric issues 
-- COLUMNS CHECKED
--   Qty, Gross_Sales_USD, Discount_USD, Net_Revenue_USD,
--   COGS_USD, Profit_USD
-- EXPECTED RESULT BEFORE FIXING: 8 rows
--   ORD-5005, ORD-5019 : negative Qty (Net_Revenue_USD turns negative too)
--   ORD-5031, ORD-5073 : Discount_USD larger than Gross_Sales_USD
--   ORD-5013, ORD-5042, ORD-5091 : COGS_USD = 0
--   ORD-5056 : outlier Qty = 500 (Gross_Sales_USD = 17000)
-- NOTE: No NULL values and no odd decimals were found

SELECT *
FROM beauty_churn.transaction_step1
WHERE
COALESCE(LEAST(Qty, Gross_Sales_USD, Net_Revenue_USD, COGS_USD, Profit_USD), 0) <= 0
OR COALESCE(Discount_USD, -1) < 0
OR Qty != ROUND(Qty)
OR Gross_Sales_USD != ROUND(Gross_Sales_USD, 2)
OR Discount_USD != ROUND(Discount_USD, 2)
OR Net_Revenue_USD != ROUND(Net_Revenue_USD, 2)
OR COGS_USD != ROUND(COGS_USD, 2)
OR Profit_USD != ROUND(Profit_USD, 2)
OR Qty > 20;

-- fix numeric issues 
-- FIXES (7 orders)
--   ORD-5005 : Qty -2 -> 2         (ABS; Gross 64 = 2 x 32)
--   ORD-5019 : Qty -5 -> 1         (Gross 34, COGS 10 and Profit 20.6 match 1 unit)
--   ORD-5031 : Discount 250 -> 5.8 (10% of Gross 58, proven by Profit 36.2)
--   ORD-5073 : Discount 300 -> 3.3 (10% of Gross 33, proven by Profit 20.7)
--   ORD-5013 : COGS 0 -> 36        (Qty 3 x Unit_Cost 12)
--   ORD-5042 : COGS 0 -> 7         (Qty 1 x Unit_Cost 7)
--   ORD-5091 : COGS 0 -> 39        (Qty 3 x Unit_Cost 13)
--
-- RECALCULATION (all rows except ORD-5056)
--   Net_Revenue_USD = Gross_Sales_USD - Discount_USD
--   Profit_USD      = Net_Revenue_USD - COGS_USD
-- INTENTIONALLY NOT FIXED
--   ORD-5056 : Qty = 500, Gross_Sales_USD = 17000 (outlier, likely a typo
--   for Qty = 1). Left as-is to be reported to the manager.
--   It would inflate total revenue by about 17,000 USD.
CREATE OR REPLACE TABLE beauty_churn.transaction_step2 AS
SELECT * REPLACE (IF(Order_ID = 'ORD-5056', Net_Revenue_USD, ROUND(Gross_Sales_USD - Discount_USD, 2)) AS Net_Revenue_USD,
IF(Order_ID = 'ORD-5056', Profit_USD, ROUND(Gross_Sales_USD - Discount_USD - COGS_USD, 2)) AS Profit_USD)
FROM 
(SELECT t.* REPLACE 
(CASE t.Order_ID WHEN 'ORD-5005' THEN 2 WHEN 'ORD-5019' THEN 1 ELSE t.Qty END AS Qty,CASE t.Order_ID WHEN 'ORD-5031' THEN 5.8 WHEN 'ORD-5073' THEN 3.3 ELSE t.Discount_USD END AS Discount_USD,
IF(t.COGS_USD = 0, t.Qty * p.Unit_Cost_USD, t.COGS_USD) AS COGS_USD)
FROM beauty_churn.transaction_step1 AS t
LEFT JOIN beauty_churn.dim_product_step5 AS p
ON t.Product_ID = p.Product_ID);

-- VALIDATE: re-run the numeric issue check on the fixed table
-- Expected: 1 row (ORD-5056, the outlier intentionally left unfixed)
SELECT *
FROM beauty_churn.transaction_step2
WHERE
  COALESCE(LEAST(Qty, Gross_Sales_USD, Net_Revenue_USD, COGS_USD, Profit_USD), 0) <= 0
  OR COALESCE(Discount_USD, -1) < 0
  OR Qty != ROUND(Qty)
  OR Gross_Sales_USD != ROUND(Gross_Sales_USD, 2)
  OR Discount_USD != ROUND(Discount_USD, 2)
  OR Net_Revenue_USD != ROUND(Net_Revenue_USD, 2)
  OR COGS_USD != ROUND(COGS_USD, 2)
  OR Profit_USD != ROUND(Profit_USD, 2)
  OR Qty > 20;


