# Problem 7: Revenue at Risk & Win-Back Priority
> Simulated stakeholder brief on a synthetic dataset.

## 1. Stakeholder Brief
**From:** Head of Growth
**Subject:** Who do we go after first, and how much money is on the table?
Hi,
We have a budget for a win-back push next quarter, but we cannot contact everyone. I need to know who we should go after first and how much money we are actually talking about. Finance also looks at a "revenue at risk" figure in our CRM, and I'm not sure I believe it. Can you help me size this and set priorities?
Thanks!

## 2. Business Questions
| What the stakeholder said | Measurable question |
|---|---|
| "How much money we are actually talking about" | How much value is at stake among At-Risk and Churned customers? |
| "I'm not sure I believe the revenue at risk figure" | Does the dataset's revenue-at-risk column follow a rule we can explain? |
| "Who we should go after first" | Which customers should be contacted first, based on recovery chances and value? |
| "We cannot contact everyone" | Why did churned customers leave, how much is each group worth, and what kind of win-back makes sense for each? |
### Assumptions
- **Value at stake:** `Avg_Order_Value_USD`, the estimated value of **one more order** from a customer. It is not lifetime value and is not guaranteed revenue.
- **Statuses:** At-Risk is `At-Risk (Missed Refill)`. Churned is `Churned`. Active customers are excluded from win-back.
- **Dataset column:** `Revenue_Lost_or_At_Risk_USD` has no documented rule and one missing value (CUST-023, where an outlier was replaced). It is used for comparison only, not for decisions.
- **Priority tiers:** based on status, days past the refill date, and buyer type (rules in Query C). The 14-day cutoff comes from Problem 2, where At-Risk customers were found to be recent (average 1.31x their refill cycle) while churned customers were far past it (average 3.69x), making recent customers easier to recover.
- **Reference date:** 10 November 2026.

## 3. Analysis
> Table paths use placeholders (beauty_churn) for privacy.
### Query A: Value at Stake by Customer Status
**Goal:** Measure how much value sits in each customer status, using a transparent definition.
```sql
SELECT
  Customer_Status,
  COUNT(*) AS customers,
  ROUND(SUM(Avg_Order_Value_USD), 2) AS one_order_value_usd,
  ROUND(SUM(Revenue_Lost_or_At_Risk_USD), 2) AS dataset_revenue_at_risk_usd,
  ROUND(SUM(Total_Lifetime_Spend_USD), 2) AS lifetime_spend_usd
FROM `beauty_churn.customers_step7`
GROUP BY Customer_Status
ORDER BY one_order_value_usd DESC;
**How it works:** Customers are grouped by status. For each status the query sums our transparent measure (the value of one more order), the dataset's own revenue-at-risk column, and lifetime spend, so the three can be compared side by side.
**Result:**
| Customer_Status | customers | one_order_value_usd | dataset_revenue_at_risk_usd | lifetime_spend_usd |
|---|---|---|---|---|
| Churned | 211 | 9,695.50 | 26,478.80 | 10,603.40 |
| Active | 104 | 5,752.51 | 0.00 | 26,955.00 |
| At-Risk (Missed Refill) | 85 | 4,064.65 | 4,064.65 | 14,043.20 |
**Takeaway:** The value of one more order from all At-Risk and Churned customers is $13,760.15 ($4,064.65 At-Risk plus $9,695.50 Churned). For At-Risk customers, the dataset's revenue-at-risk column matches this measure exactly. For Churned customers it does not: the dataset shows $26,478.80, about 2.7 times the value of one more order ($9,695.50), so adding the dataset's column across both groups ($30,543.45) would give more than double the transparent figure.
