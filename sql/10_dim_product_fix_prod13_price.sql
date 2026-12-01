-- DIM PRODUCT: FIX PROD-13 RETAIL PRICE
-- Source: dim_product_step5 | Output: dim_product_step6
-- PROD-13 had Retail_Price_USD = 9, below Unit_Cost_USD = 14 (likely a typo).
-- All 29 transactions of PROD-13 show a unit price of 52 (Gross / Qty),
-- and unit cost matches 14. Price corrected to 52, flag set to FALSE.
-- Expected: 1 row, price 52, is_price_below_cost = false.

CREATE OR REPLACE TABLE beauty_churn.dim_product_step6 AS
SELECT * REPLACE (IF(Product_ID = 'PROD-13', 52, Retail_Price_USD) AS Retail_Price_USD,IF(Product_ID = 'PROD-13', FALSE, is_price_below_cost) AS is_price_below_cost)
FROM beauty_churn.dim_product_step5;

-- VALIDATE: show only the corrected row
-- Expected: 1 row, Retail_Price_USD = 52 and is_price_below_cost = false
SELECT Product_ID, Product_Name, Unit_Cost_USD, Retail_Price_USD, is_price_below_cost
FROM beauty_churn.dim_product_step6
WHERE Product_ID = 'PROD-13';
