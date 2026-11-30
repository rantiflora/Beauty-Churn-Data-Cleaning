-- Purpose : find dirty Customer_Segment values by listing every distinct
--           value with its row count
-- Input   : customers_step2 (400 rows)
-- Result  : 6 distinct values instead of the expected 4
--           Non-standard (1 row each):
--             'promo hunter'            (CUST-061) -> Promo Hunter
--             'VIP skincare enthusiast' (CUST-076) -> VIP Skincare Enthusiast

SELECT Customer_Segment, COUNT(*) AS total_rows
FROM beauty_churn.customers_step2
GROUP BY Customer_Segment
ORDER BY total_rows DESC;

-- clean_segment
-- Purpose : standardize Customer_Segment capitalization
-- Input   : customers_step2 (400 rows)
-- Output  : customers_step3 (400 rows)

CREATE OR REPLACE TABLE beauty_churn.customers_step3 AS
SELECT * REPLACE (
  CASE
    WHEN LOWER(TRIM(Customer_Segment)) = 'promo hunter' THEN 'Promo Hunter'
    WHEN LOWER(TRIM(Customer_Segment)) = 'vip skincare enthusiast' THEN 'VIP Skincare Enthusiast'
    ELSE Customer_Segment
  END AS Customer_Segment
)
FROM beauty_churn.customers_step2;
