-- find_dirty_country
-- Purpose : find non-standard Country values and label the problem
-- Result  : 4 rows (CUST-003, CUST-016, CUST-029, CUST-045)

SELECT
  Customer_ID,
  Country,
  CASE
    WHEN Country LIKE '%.%' THEN 'Abbreviation with dots'
    WHEN Country = LOWER(Country) AND LENGTH(Country) <= 3 THEN 'Lowercase abbreviation'
    WHEN Country = LOWER(Country) THEN 'All lowercase'
    ELSE 'Typo'
  END AS problem
FROM beauty_churn.customers_step1
WHERE Country NOT IN ('United States', 'United Kingdom', 'Australia', 'Germany')
ORDER BY Customer_ID;

-- clean_country
-- Purpose : standardize Country values (casing, abbreviations, typo)
-- Input   : customers_step1 (400 rows)
-- Output  : customers_step2 (400 rows)
--
--CREATE OR REPLACE TABLE beauty_churn.customers_step2 AS
SELECT * REPLACE (
  CASE
    WHEN LOWER(TRIM(Country)) IN ('united states', 'u.s.a.') THEN 'United States'
    WHEN LOWER(TRIM(Country)) = 'uk' THEN 'United Kingdom'
    WHEN LOWER(TRIM(Country)) = 'austrlia' THEN 'Australia'
    ELSE Country
  END AS Country
)
FROM beauty_churn.customers_step1;

-- validate_country
-- Purpose : show the previously dirty Country rows before and after cleaning
-- Result  : 4 rows (CUST-003, CUST-016, CUST-029, CUST-045), all standardized

SELECT
  b.Customer_ID,
  b.Country AS country_before,
  a.Country AS country_after
FROM beauty_churn.customers_step1 AS b
JOIN beauty_churn.customers_step2 AS a
  ON b.Customer_ID = a.Customer_ID
WHERE b.Country != a.Country
ORDER BY b.Customer_ID;
