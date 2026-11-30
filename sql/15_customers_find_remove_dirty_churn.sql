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
