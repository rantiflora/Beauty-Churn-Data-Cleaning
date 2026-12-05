# Problem 6: Revenue at Risk & Win-Back Priority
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


### Query B: Does the Dataset's Revenue-at-Risk Column Follow a Clear Rule?
**Goal:** Test the dataset's revenue-at-risk column by expressing it as a multiple of each customer's average order value.
```sql
SELECT
  Customer_Status,
  Buyer_Type,
  COUNT(*) AS customers,
  COUNTIF(Revenue_Lost_or_At_Risk_USD IS NULL) AS missing_values,
  ROUND(AVG(SAFE_DIVIDE(Revenue_Lost_or_At_Risk_USD, Avg_Order_Value_USD)), 2) AS avg_multiple_of_aov,
  ROUND(MIN(SAFE_DIVIDE(Revenue_Lost_or_At_Risk_USD, Avg_Order_Value_USD)), 2) AS min_multiple,
  ROUND(MAX(SAFE_DIVIDE(Revenue_Lost_or_At_Risk_USD, Avg_Order_Value_USD)), 2) AS max_multiple
FROM beauty_churn.customers_step7
WHERE Customer_Status != 'Active'
GROUP BY Customer_Status, Buyer_Type
ORDER BY Customer_Status, Buyer_Type;
**How it works:** For each At-Risk or Churned customer, the query divides the dataset's revenue-at-risk value by their average order value. If the column follows a simple rule, this multiple should be constant within a group. `SAFE_DIVIDE` returns NULL instead of an error for the one missing value.
**Result:**
| Customer_Status | Buyer_Type | customers | missing_values | avg_multiple_of_aov | min_multiple | max_multiple |
|---|---|---|---|---|---|---|
| At-Risk (Missed Refill) | Repeat Buyer (2+ Orders) | 85 | 0 | 1.0 | 1.0 | 1.0 |
| Churned | One-Time Buyer (1 Order) | 197 | 1 | 2.65 | 0.5 | 7.0 |
| Churned | Repeat Buyer (2+ Orders) | 14 | 0 | 3.12 | 0.67 | 7.0 |
**Takeaway:** For At-Risk customers the dataset's revenue-at-risk column follows a clear rule: it equals exactly one average order (1.0x for all 85 customers). For Churned customers there is no constant rule: the column ranges from 0.5x to 7.0x of average order value for both one-time and repeat buyers, averaging 2.65x and 3.12x. Because the churned figures cannot be explained by a documented rule, the dataset column is not used for decisions in this analysis; the transparent measure (one average order) is used instead.

### Query C: Win-Back Priority Tiers
**Goal:** Rank At-Risk and Churned customers into priority tiers and see how much value sits in each.
```sql
SELECT
  CASE
    WHEN Customer_Status LIKE 'At-Risk%'
         AND Days_Since_Last_Order - Expected_Refill_Days <= 14
      THEN '1. At-Risk, 0-14 days past refill'
    WHEN Customer_Status LIKE 'At-Risk%'
      THEN '2. At-Risk, 15+ days past refill'
    WHEN Customer_Status = 'Churned' AND Total_Orders > 1
      THEN '3. Churned, repeat buyers'
    ELSE '4. Churned, one-time buyers'
  END AS priority_tier,
  COUNT(*) AS customers,
  ROUND(SUM(Avg_Order_Value_USD), 2) AS one_order_value_usd,
  ROUND(100 * SUM(Avg_Order_Value_USD) / SUM(SUM(Avg_Order_Value_USD)) OVER (), 1) AS pct_of_value,
  ROUND(AVG(Avg_Order_Value_USD), 2) AS avg_order_value_usd,
  ROUND(AVG(Total_Lifetime_Spend_USD), 2) AS avg_lifetime_spend_usd
FROM beauty_churn.customers_step7
WHERE Customer_Status != 'Active'
GROUP BY priority_tier
ORDER BY priority_tier;
**How it works:** `CASE WHEN` assigns each At-Risk or Churned customer to one of four tiers, checked from top to bottom. Customers are then grouped by tier, and the query sums the value of one more order, shows each tier's share of the total (window function `SUM(SUM(...)) OVER ()`), and shows average order value and lifetime spend.
**Result:**
| priority_tier | customers | one_order_value_usd | pct_of_value | avg_order_value_usd | avg_lifetime_spend_usd |
|---|---|---|---|---|---|
| 1. At-Risk, 0-14 days past refill | 55 | 2,426.47 | 17.6 | 44.12 | 137.70 |
| 2. At-Risk, 15+ days past refill | 30 | 1,638.18 | 11.9 | 54.61 | 215.66 |
| 3. Churned, repeat buyers | 14 | 907.90 | 6.6 | 64.85 | 129.70 |
| 4. Churned, one-time buyers | 197 | 8,787.60 | 63.9 | 44.61 | 44.61 |
**Takeaway:** The 85 At-Risk customers (tiers 1 and 2) hold $4,064.65, or 29.5% of the value at stake, and have already proven themselves as buyers, with average lifetime spend of $137.70 to $215.66. The 197 churned one-time buyers (tier 4) make up two thirds of the customers and 63.9% of the value, but each has spent only $44.61 in total, a single order. The 14 churned repeat buyers (tier 3) are a small group with the highest average order value ($64.85).

### Query D: Value of Churned Customers by Churn Reason
**Goal:** See how much value each churn reason represents, to decide what kind of win-back effort is worthwhile.
```sql
SELECT
  Churn_Reason,
  COUNT(*) AS churned_customers,
  ROUND(SUM(Avg_Order_Value_USD), 2) AS one_order_value_usd,
  ROUND(100 * SUM(Avg_Order_Value_USD) / SUM(SUM(Avg_Order_Value_USD)) OVER (), 1) AS pct_of_value,
  ROUND(AVG(Avg_Order_Value_USD), 2) AS avg_order_value_usd,
  ROUND(AVG(Total_Lifetime_Spend_USD), 2) AS avg_lifetime_spend_usd
FROM beauty_churn.customers_step7
WHERE Customer_Status = 'Churned'
GROUP BY Churn_Reason
ORDER BY one_order_value_usd DESC;
**How it works:** Only churned customers are kept and grouped by churn reason. For each reason the query counts customers, sums the value of one more order, shows each reason's share of the total, and shows average order value and lifetime spend.
**Result:**
| Churn_Reason | churned_customers | one_order_value_usd | pct_of_value | avg_order_value_usd | avg_lifetime_spend_usd |
|---|---|---|---|---|---|
| Skin Irritation / Purging Reaction | 76 | 4,261.30 | 44.0 | 56.07 | 68.02 |
| Competitor Promo / Price Sensitive | 65 | 2,785.50 | 28.7 | 42.85 | 42.85 |
| Only Bought for Flash Sale Discount | 35 | 1,427.25 | 14.7 | 40.78 | 40.78 |
| Shipping Cost Too High | 31 | 1,071.75 | 11.1 | 34.57 | 34.57 |
| Unknown / Unspecified | 4 | 149.70 | 1.5 | 37.42 | 37.42 |
**Takeaway:** Skin irritation is the single most valuable churn reason: 76 customers (36% of churned customers) hold $4,261.30, or 44.0% of churned value, and they also have the highest average order value ($56.07) and lifetime spend ($68.02). The three commercial reasons together (price and competitor promotions, flash-sale-only buying, and shipping cost) cover 131 customers and 54.5% of the value, but these customers have lower order values ($34.57 to $42.85) and have each made only a single purchase.

### Query E: Does the Dataset's Churned Revenue-at-Risk Grow with Time Away?
**Goal:** Test whether the dataset's revenue-at-risk figure for churned customers rises the longer a customer has been gone.
```sql
SELECT
  ROUND(CORR(Days_Since_Last_Order,
             SAFE_DIVIDE(Revenue_Lost_or_At_Risk_USD, Avg_Order_Value_USD)), 2) AS corr_days_vs_multiple
FROM beauty_churn.customers_step7
WHERE Customer_Status = 'Churned';
```
**How it works:** `CORR` measures how strongly two values move together, from -1 (opposite directions) through 0 (no relationship) to 1 (move together). Here it compares days since last order with the revenue-at-risk multiple (the dataset value divided by average order value), for churned customers only.
**Result:**
| corr_days_vs_multiple |
|---|
| 0.84 |
**Takeaway:** The correlation is 0.84, a strong positive relationship: the longer a churned customer has been gone, the higher the dataset's revenue-at-risk figure. This explains why the churned total ($26,478.80) is so much larger than one average order, and it means the column gives its highest values to the customers who have been away longest and are the least likely to return.


## 4. Insights, Recommendations & limitations

### Insight 1: The value at stake is about $13,760, less than half of what the dataset's column suggests
- **Finding:** The value of one more order from all 296 At-Risk and Churned customers is $13,760.15 ($4,064.65 At-Risk plus $9,695.50 Churned). The dataset's revenue-at-risk column adds up to $30,543.45, more than double. For At-Risk customers the two match exactly, but for Churned customers the dataset figure ($26,478.80) is about 2.7 times the value of one more order and ranges from 0.5x to 7.0x of average order value with no constant rule. A correlation check (Query E) shows that this churned figure rises with time since last order (correlation of 0.84), so it gives its highest values to the customers who have been gone longest and are the least likely to return.
- **Why it matters:** Sizing a win-back budget on the larger figure would overstate the opportunity and push effort toward the hardest customers to recover.
- **Recommendation:** Use the transparent measure (one average order) to size the win-back budget, and present it as a ceiling, not a forecast, since not every customer will buy again. Ask the data owner or finance to document or correct the revenue-at-risk column before it is used for decisions.

### Insight 2: At-Risk customers are the best first targets
- **Finding:** The 85 At-Risk customers (tiers 1 and 2) hold $4,064.65, or 29.5% of the value at stake, with average lifetime spend of $137.70 to $215.66 each. The 197 churned one-time buyers hold 63.9% of the value because there are so many of them, but each has spent only $44.61, a single order. The 14 churned repeat buyers are a small group with the highest average order value ($64.85).
- **Why it matters:** Customer count and value per customer are different things. The biggest pool of value sits with customers who have shown the least loyalty and are furthest past their refill cycle (Problem 2).
- **Recommendation:** Contact in this order: tier 1 (55 customers, 0 to 14 days past refill) first, then tier 2 (30 customers), then tier 3 with a more personal approach, and tier 4 only with low-cost automated messages. Test a plain refill reminder against a reminder with an offer before defaulting to discounts (see Problem 2), and measure recovery by tier to check whether the priority order holds.

### Insight 3: The churn reason should decide the win-back approach
- **Finding:** Skin irritation is the most valuable reason among churned customers: 76 customers (36%) hold $4,261.30, or 44.0% of churned value, with the highest average order value ($56.07) and lifetime spend ($68.02). The three commercial reasons (price and competitor promotions, flash-sale-only buying, shipping cost) cover 131 customers and 54.5% of the value, but with lower order values ($34.57 to $42.85) and a single purchase each.
- **Why it matters:** A discount does not fix a skin reaction, and onboarding guidance does not fix a price problem. Treating all churned customers the same would waste budget on one group and miss the other.
- **Recommendation:** For irritation churn, lead with a gentle product sample and the gentler starter routine from Problem 3 rather than a discount. For shipping-related churn, test a free-shipping threshold (see Problem 5). Do not chase flash-sale-only customers with deeper discounts, since they are the lowest-value group and left because of the discount itself.

### Limitations
- The value at stake is one average order per customer. It assumes every contacted customer buys once more, so it is an upper bound, and no win-back results exist to estimate real recovery rates. The priority order rests on the assumption that recently lapsed customers are easier to recover, which is untested.
- The dataset's revenue-at-risk column has no documented rule and one missing value (CUST-023).The link between time away and the dataset's revenue-at-risk figure is a correlation (0.84, Query E), not a documented rule, so it does not show how the figure was calculated.
- The 14-day cutoff between tiers 1 and 2 is a working threshold, and other cutoffs were not tested.
- Churn reasons are labels in the dataset, not survey answers, and skin irritation is only a proxy for actual reactions.
- Days past refill are measured as of 10 November 2026, so the tiers shift every day and the list would need refreshing before use.
- The dataset appears synthetic, so real-world recovery patterns would likely differ.

---
