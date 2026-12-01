
-- Purpose : find negative Days_Since_Last_Order (impossible value) and
--           check whether the problem is the date or the days
-- Input   : customers_step4 (400 rows)
-- Result  : 3 rows (CUST-011, CUST-034, CUST-089)

SELECT
  Customer_ID,
  Last_Order_Date,
  Days_Since_Last_Order AS stored_days,
  DATE_DIFF(DATE '2026-11-10', Last_Order_Date, DAY) AS calculated_days,
  CASE
    WHEN Last_Order_Date > DATE '2026-11-10' THEN 'Future date'
    ELSE 'Valid date, wrong days'
  END AS problem
FROM beauty_churn.customers_step4
WHERE Days_Since_Last_Order < 0
ORDER BY Customer_ID;

-- 15_clean_dates
-- Purpose : fix future Last_Order_Date and recalculate Days_Since_Last_Order
-- Input   : customers_step4 (400 rows)
-- Output  : customers_step5 (400 rows)
-- Note    : CUST-011 and CUST-034 dates come from the transaction table;
--           CUST-089 keeps its date, only its days are recalculated
--           (reference date = 2026-11-10)

CREATE OR REPLACE TABLE beauty_churn.customers_step5 AS
SELECT * REPLACE (
  CASE Customer_ID
    WHEN 'CUST-011' THEN DATE '2026-03-26'
    WHEN 'CUST-034' THEN DATE '2026-05-29'
    ELSE Last_Order_Date
  END AS Last_Order_Date,
  DATE_DIFF(
    DATE '2026-11-10',
    CASE Customer_ID
      WHEN 'CUST-011' THEN DATE '2026-03-26'
      WHEN 'CUST-034' THEN DATE '2026-05-29'
      ELSE Last_Order_Date
    END,
    DAY
  ) AS Days_Since_Last_Order
)
FROM beauty_churn.customers_step4;

-- validate_dates
-- Purpose : show the previously dirty Last_Order_Date / Days_Since_Last_Order rows
--           before and after cleaning
-- Result  : 3 rows (CUST-011, CUST-034, CUST-089), no future dates or negative days left

SELECT
  b.Customer_ID,
  b.Last_Order_Date AS last_order_date_before,
  a.Last_Order_Date AS last_order_date_after,
  b.Days_Since_Last_Order AS days_before,
  a.Days_Since_Last_Order AS days_after
FROM beauty_churn.customers_step4 AS b
JOIN beauty_churn.customers_step5 AS a
  ON b.Customer_ID = a.Customer_ID
WHERE b.Last_Order_Date != a.Last_Order_Date
   OR b.Days_Since_Last_Order != a.Days_Since_Last_Order
ORDER BY b.Customer_ID;
