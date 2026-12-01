-- find_price_below_cost
-- Purpose: find products priced below their unit cost
-- Result: 1 row, PROD-13 (cost 14, price 9) 
SELECT Product_ID,Product_Name,Unit_Cost_USD,Retail_Price_USD FROM beauty_churn.dim_product_step3 WHERE Retail_Price_USD < Unit_COST_USD;

-- fix_price_below_cost
-- Purpose: find products priced below their unit cost
-- Result: 1 row, PROD-13 (cost 14, price 9)
CREATE OR REPLACE TABLE beauty_churn.dim_product_step5 AS SELECT *,Retail_Price_USD <Unit_Cost_USD AS is_price_below_cost FROM beauty_churn.dim_product_step4;


-- validate
-- Purpose: confirm PROD-13 is flagged, its price is untouched, and no other row is flagged
-- Result: total_rows = 18, flagged_rows = 1, prod_13_flagged = TRUE, prod_13_price = 9, missed_rows = 0
SELECT
  COUNT(*) AS total_rows,
  COUNTIF(is_price_below_cost) AS flagged_rows,
  MAX(IF(Product_ID = 'PROD-13', is_price_below_cost, NULL)) AS prod_13_flagged,
  MAX(IF(Product_ID = 'PROD-13', Retail_Price_USD, NULL)) AS prod_13_price,
  COUNTIF(Retail_Price_USD < Unit_Cost_USD AND NOT is_price_below_cost) AS missed_rows
FROM beauty_churn.dim_product_step5;
