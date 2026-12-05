## Problem 4: refill cycle
> Table paths use placeholders (beauty_churn.customers_step7) for privacy.

# Problem 2: Refill Cycle & Reorder Timing
> Simulated stakeholder brief on a synthetic dataset.

## 1. Stakeholder Brief
**From:** Head of Growth
**Subject:** Customers should be reordering by now. Where are they?
Hi,
Skincare runs out, so customers should come back every month or two. But it feels like a lot of them have gone quiet. I need to know how many customers we have actually lost, whether our Active / At-Risk / Churned labels can be trusted, when customers really reorder compared with what we expect, and which lapsed customers are still worth a reminder. Could you take a look?
Thanks!

## 2. Business Questions
| What the stakeholder said | Measurable question |
|---|---|
| "How many customers we have actually lost" | What share of customers is Active, At-Risk, and Churned? |
| "Whether our labels can be trusted" | Do the status labels follow a consistent rule based on days since last order vs expected refill days? |
| "When customers really reorder compared with what we expect" | How many days pass between a customer's orders, compared with the product's expected refill days? |
| "Which lapsed customers are still worth a reminder" | How many At-Risk customers are only just past their refill date, and how much value do they represent? |
### Assumptions
- **Status:** `Customer_Status` (Active, At-Risk, Churned) is used as given in the dataset. The rule behind the labels is not documented, so Query B tests it.
- **Refill ratio:** `Days_Since_Last_Order / Expected_Refill_Days`. A ratio above 1.0 means the customer is past their expected refill date.
- **Reorder gap:** days between two consecutive orders of the same customer, compared with the expected refill days of the **previous** product (the one that was running out).
- **Rescue window:** At-Risk customers are grouped by days past refill (0-14, 15-30, 31+). These cutoffs are working thresholds, not tested.
- **Value:** `Avg_Order_Value_USD`, the estimated value of **one more order** (not lifetime value), used instead of `Revenue_Lost_or_At_Risk_USD`, whose rule is not documented.
- **Reference date:** 10 November 2026.

## 3. Analysis
> Table paths use placeholders (beauty_churn) for privacy.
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

## 4. Insight,recommendation & limitations

### Insight 1: Most of the base is lost, but the At-Risk group is still recoverable
- **Finding:** 52.8% of customers have already churned and 21.3% (85 customers) are At-Risk, so about 74% of the base is lost or at risk. However, the At-Risk group is fresh: 55 of 85 (64.7%) are 14 days or less past their refill date, worth about $2,426 in one more order (roughly 60% of the $4,065 at stake), and 97.6% are within 30 days.
- **Why it matters:** Win-back gets harder the longer a customer stays away. Churned customers sit at an average of 3.69x their refill cycle, while At-Risk customers sit at 1.31x. The cheapest customers to save are the ones who have only just missed their refill.
- **Recommendation:** Run a win-back campaign for At-Risk customers first, starting with those 14 days or less past due. Prioritize by days past refill so the freshest, highest-value customers are contacted within days, not weeks.

### Insight 2: Reorder timing does not follow the product's refill days
- **Finding:** Customers reorder after about 40 days (range 32 to 48) whether the product is expected to last 30, 45, or 60 days. 30-day products are reordered about 9.5 days late, and 60-day products about 20 days early.
- **Why it matters:** Reminders timed to `Expected_Refill_Days` would reach 30-day product customers too early in their buying pattern and 60-day product customers too late. The actual buying rhythm is a better guide than the label on the product.
- **Recommendation:** Test a reminder sent around day 30 to 35 after an order, just before the typical 32 to 48 day reorder window, and compare it with reminders based on per-product refill days. Measure reorder rate for each version before rolling out.

### Insight 3: Status labels are unreliable between At-Risk and Churned
- **Finding:** Active customers are cleanly defined (refill ratio of 1.0 or below). But At-Risk (ratio up to 2.17) and Churned (from 1.33) overlap, so customers with a ratio between 1.33 and 2.17 can carry either label.
- **Why it matters:** If marketing relies on labels alone, similar customers may get different treatment, and some recoverable customers may be written off as churned.
- **Recommendation:** Segment customers by refill ratio using clear, documented bands instead of the existing labels, and confirm with the data owner how At-Risk and Churned are assigned. Where possible, try non-discount reminders before discount offers, since discount-led acquisition produced low-value customers in Problem 1.

### Limitations
- The $4,065 figure is the value of **one additional order** (average order value), not lifetime value or confirmed lost revenue. Not every At-Risk customer will return.
- Status labels come with the dataset and their assignment rule is not documented, so the At-Risk and Churned overlap could not be explained.
- The reorder gap analysis covers only the 583 reorders of repeat buyers, so it describes customers who came back, not those who left.
- The reorder gap range (32 to 48 days, almost identical across products) is unusually uniform, a sign of a synthetic dataset. Real data would likely show more variation.
- There is no data on past reminder campaigns, so recommendations are hypotheses to test, not proven fixes.
- Days since last order is measured against the 10 November 2026 snapshot date.
