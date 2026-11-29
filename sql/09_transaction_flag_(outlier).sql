-- 10 | TRANSACTION: FLAG OUTLIER
-- Source: transaction_step2 | Output: transaction_step3
-- ORD-5056 has Qty = 500 (Gross 17000), far above normal (1 to 3).
-- Not corrected, only flagged with is_outlier (TRUE when Qty > 20).
-- Expected: 1 row TRUE, 982 rows FALSE, 983 total.

CREATE OR REPLACE TABLE beauty_churn.transaction_step3 AS SELECT *,Qty>20 AS is_outlier FROM Beauty_churn.transaction_step2;
