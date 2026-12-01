-- Purpose : list every distinct Churn_Reason with its row count, and show
--           the Customer_IDs only for missing values (NULL, blank, placeholder)
-- Input   : customers_step3 (400 rows)

SELECT
  Churn_Reason,
  COUNT(*) AS total_rows,
  STRING_AGG(
    IF(Churn_Reason IS NULL OR TRIM(Churn_Reason) = '' OR Churn_Reason = '[NULL / MISSING]',
       Customer_ID, NULL),
    ', ' ORDER BY Customer_ID
  ) AS missing_ids
FROM beauty_churn.customers_step3
GROUP BY Churn_Reason
ORDER BY total_rows DESC;

-- clean_churn_reason.
-- Purpose : replace missing Churn_Reason (placeholder) with 'Unknown / Unspecified'
-- Input   : customers_step3 (400 rows)
-- Output  : customers_step4 (400 rows)

CREATE OR REPLACE TABLE beauty_churn.customers_step4 AS
SELECT * REPLACE (
  CASE
    WHEN Churn_Reason IS NULL
      OR TRIM(Churn_Reason) = ''
      OR Churn_Reason = '[NULL / MISSING]'
    THEN 'Unknown / Unspecified'
    ELSE Churn_Reason
  END AS Churn_Reason
)
FROM beauty_churn.customers_step3;

-- validate_churn_reason
-- Purpose : show the previously missing Churn_Reason rows before and after cleaning
-- Result  : 4 rows (CUST-001, CUST-003, CUST-004, CUST-005), all replaced
--           with 'Unknown / Unspecified'

SELECT
  b.Customer_ID,
  b.Customer_Status,
  b.Churn_Reason AS churn_reason_before,
  a.Churn_Reason AS churn_reason_after
FROM beauty_churn.customers_step3 AS b
JOIN beauty_churn.customers_step4 AS a
  ON b.Customer_ID = a.Customer_ID
WHERE b.Churn_Reason != a.Churn_Reason
ORDER BY b.Customer_ID;
