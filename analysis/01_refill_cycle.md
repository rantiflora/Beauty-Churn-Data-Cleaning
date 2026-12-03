## 3. Analysis
> Table paths use placeholders (beauty_churn.customers_step7) for privacy.

### Query A: Customer Status Distribution
**Goal:** See how customers are split across Active, At-Risk, and Churned status.
```sql
SELECT
  Customer_Status,
  COUNT(*) AS customers,
  ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_customers
FROM beauty_churn.customers_step7
GROUP BY Customer_Status
ORDER BY customers DESC;
**How it works:** Customers are grouped by status and counted. `SUM(COUNT(*)) OVER ()` is a window function that returns the total number of customers, so each group's count can be turned into a percentage.
| Customer_Status | customers | pct_customers |
|---|---|---|
| Churned | 211 | 52.8 |
| Active | 104 | 26.0 |
| At-Risk (Missed Refill) | 85 | 21.3 |
**Takeaway:** More than half of all customers (52.8%, or 211 out of 400) have already churned, and only 26.0% are still active. Another 21.3% (85 customers) are At-Risk, meaning they have passed their expected refill date but are not yet labeled as churned. In total, about 74% of the customer base is either lost or at risk of being lost.

### Query B: Refill Ratio by Status (Validating the Labels)
**Goal:** Check whether status labels follow a consistent rule based on the refill ratio (days since last order divided by expected refill days).
```sql
SELECT
  Customer_Status,
  COUNT(*) AS customers,
  ROUND(MIN(Days_Since_Last_Order / Expected_Refill_Days), 2) AS min_ratio,
  ROUND(AVG(Days_Since_Last_Order / Expected_Refill_Days), 2) AS avg_ratio,
  ROUND(MAX(Days_Since_Last_Order / Expected_Refill_Days), 2) AS max_ratio
FROM beauty_churn.customers_step7
GROUP BY Customer_Status
ORDER BY avg_ratio;
**Result:**
| Customer_Status | customers | min_ratio | avg_ratio | max_ratio |
|---|---|---|---|---|
| Active | 104 | 0.04 | 0.50 | 1.00 |
| At-Risk (Missed Refill) | 85 | 1.05 | 1.31 | 2.17 |
| Churned | 211 | 1.33 | 3.69 | 7.97 |
**Takeaway:** The Active label follows a clean rule: every Active customer has a refill ratio of 1.0 or below, meaning they are still within their expected usage cycle. The boundary between At-Risk and Churned is not clean: At-Risk ratios reach up to 2.17, while Churned starts at 1.33, so customers with a ratio between 1.33 and 2.17 can carry either label. The average Churned customer is already at 3.69x their expected refill cycle, far beyond the At-Risk average of 1.31x.

### Query C: Actual Reorder Gap vs Expected Refill Days
**Goal:** Check when customers actually reorder, compared with the expected refill days of the product they bought.
```sql
WITH order_gaps AS (
  SELECT
    Customer_ID,
    Order_Date,
    LAG(Order_Date) OVER (PARTITION BY Customer_ID ORDER BY Order_Date) AS prev_order_date,
    LAG(Product_ID) OVER (PARTITION BY Customer_ID ORDER BY Order_Date) AS prev_product_id
  FROM beauty_churn.transaction_step4
)
SELECT
  p.Expected_Refill_Days,
  COUNT(*) AS reorders,
  ROUND(AVG(DATE_DIFF(g.Order_Date, g.prev_order_date, DAY)), 1) AS avg_actual_gap_days,
  MIN(DATE_DIFF(g.Order_Date, g.prev_order_date, DAY)) AS min_gap_days,
  MAX(DATE_DIFF(g.Order_Date, g.prev_order_date, DAY)) AS max_gap_days
FROM order_gaps g
JOIN beauty_churn.dim_product_step6 p
  ON g.prev_product_id = p.Product_ID
WHERE g.prev_order_date IS NOT NULL
GROUP BY p.Expected_Refill_Days
ORDER BY p.Expected_Refill_Days;
**How it works:**
- `LAG()` is a window function that pulls the date and product from the customer's **previous** order (`PARTITION BY Customer_ID` keeps each customer separate, `ORDER BY Order_Date` puts orders in time order).
- `WHERE g.prev_order_date IS NOT NULL` removes each customer's first order, because it has no previous order to compare with.
- The result is joined to `products` using the **previous** product, so the gap is compared with the refill cycle of the product that was running out.
- `DATE_DIFF(..., DAY)` calculates the number of days between the two orders.
**Result:**
| Expected_Refill_Days | reorders | avg_actual_gap_days | min_gap_days | max_gap_days |
|---|---|---|---|---|
| 30 | 110 | 39.5 | 32 | 48 |
| 45 | 401 | 39.9 | 32 | 48 |
| 60 | 72 | 40.3 | 32 | 48 |
**Takeaway:** Customers reorder after roughly 40 days regardless of the product's expected refill cycle. Products with a 30-day cycle are reordered about 9.5 days later than expected, while products with a 60-day cycle are reordered about 20 days earlier than expected. The gap range is identical for all three groups (32 to 48 days), so the product's expected refill days do not appear to drive when customers actually reorder.
*Note: This covers only the 583 reorders made by repeat buyers, so it describes customers who came back, not those who left.*

### Query D: At-Risk Customers Within the Rescue Window
**Goal:** See how many At-Risk customers have only just passed their expected refill date (still recoverable) and how much value they represent.
```sql
SELECT
  CASE
    WHEN Days_Since_Last_Order - Expected_Refill_Days <= 14 THEN '1. 0-14 days past refill'
    WHEN Days_Since_Last_Order - Expected_Refill_Days <= 30 THEN '2. 15-30 days past refill'
    ELSE '3. 31+ days past refill'
  END AS days_past_refill_bucket,
  COUNT(*) AS at_risk_customers,
  ROUND(AVG(Days_Since_Last_Order - Expected_Refill_Days), 1) AS avg_days_past_refill,
  ROUND(SUM(Avg_Order_Value_USD), 2) AS next_order_value_usd
FROM beauty_churn.customers_step7
WHERE Customer_Status LIKE 'At-Risk%'
GROUP BY days_past_refill_bucket
ORDER BY days_past_refill_bucket;
**How it works:**
- `Days_Since_Last_Order - Expected_Refill_Days` shows how many days a customer is **past** their expected refill date.
- `CASE WHEN` groups At-Risk customers into three buckets by how overdue they are.
- `SUM(Avg_Order_Value_USD)` estimates the value of **one more order** from every customer in a bucket. It is used instead of the dataset's `Revenue_Lost_or_At_Risk_USD` column, whose calculation is not documented.
- `WHERE Customer_Status LIKE 'At-Risk%'` keeps only At-Risk customers.
**Result:**
| days_past_refill_bucket | at_risk_customers | avg_days_past_refill | next_order_value_usd |
|---|---|---|---|
| 1. 0-14 days past refill | 55 | 7.5 | 2,426.47 |
| 2. 15-30 days past refill | 28 | 19.4 | 1,532.98 |
| 3. 31+ days past refill | 2 | 33.5 | 105.20 |
**Takeaway:** Most At-Risk customers have only just missed their refill date: 55 of 85 (64.7%) are 14 days or less past due, worth about $2,426 in a single next order, roughly 60% of the total $4,065 at stake. Almost all At-Risk customers (83 of 85, or 97.6%) are within 30 days of their refill date, so the rescue window is short and most of these customers are still recoverable.
*Note: Value is the estimated worth of one additional order (average order value per customer), not lifetime value.*

