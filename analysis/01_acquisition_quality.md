# PROBLEM 1: Acquisition Quality & One-Time Buyers
> Simulated stakeholder brief on a synthetic dataset.

## 1. Stakeholder Brief
**From:** Head of Growth
**Subject:** New buyers don't seem to come back
Hi, the marketing team spent a lot on TikTok and Instagram Ads, and new customers did increase. But I have a feeling many of them buy once and disappear. I'm not sure which channel is actually worth it. Can you take a look?

## 2. Business Questions
| What the stakeholder said | Measurable question |
|---|---|
| "many buy only once" | What % of customers are one-time buyers? |
| "which channel is worth it" | Per channel: what % are repeat buyers? |
| "worth it" (money) | Per channel: discount (% of gross sales) and profit per customer? |
**Assumptions**
- One-time buyer = `Total_Orders = 1`
- "Worth it" = profit per customer after discount

## 3. Analysis

### Query A: Overall One-Time Buyer Rate
**Goal:** Measure what share of all customers purchased only once.
```sql
SELECT
  COUNT(*) AS total_customers,
  COUNTIF(Buyer_Type LIKE 'One-Time%') AS one_time_buyers,
  ROUND(100 * COUNTIF(Buyer_Type LIKE 'One-Time%') / COUNT(*), 1) AS pct_one_time
FROM beauty_churn.customers_step7;
**How it works:** `COUNTIF` counts only the rows that meet the condition, so the query counts one-time buyers and divides them by the total number of customers to get a percentage.
**Result:**
| total_customers | one_time_buyers | pct_one_time |
|---|---|---|
| 400 | 197 | 49.3 |
**Takeaway:** Nearly half of all customers (49.3%, or 197 out of 400) bought only once and never returned. For a skincare brand, where products are used up and need regular refilling, this signals a serious retention problem right after the first purchase.

### Query B: Repeat Rate by Acquisition Channel
**Goal:** Compare how many customers come back to buy again, by channel.
```sql
SELECT
  Acquisition_Channel,
  COUNT(*) AS customers,
  ROUND(100 * COUNTIF(Total_Orders > 1) / COUNT(*), 1) AS pct_repeat
FROM beauty_churn.customers_step7
GROUP BY Acquisition_Channel
ORDER BY pct_repeat;
**How it works:** Customers are grouped by channel. Within each group, the query counts those with more than one order and divides by the group size. Results are sorted from the lowest to the highest repeat rate.
| Acquisition_Channel | customers | pct_repeat |
|---|---|---|
| TikTok Flash Sale | 141 | 12.8 |
| Instagram ads | 127 | 54.3 |
| Organic & Derma Quiz | 97 | 83.5 |
| Friend Referral | 35 | 100.0 |
**Takeaway:** TikTok Flash Sale brings the most customers (141) but has the lowest repeat rate (12.8%), while Friend Referral has the fewest (35) but a 100% repeat rate. Customer volume does not reflect customer quality.

### Query C: Discount Rate and Profit per Customer by Channel
**Goal:** Check whether each channel is financially worthwhile after discounts.
```sql
SELECT
  Acquisition_Channel,
  ROUND(100 * SUM(t.Discount_USD) / SUM(t.Gross_Sales_USD), 1) AS discount_pct,
  ROUND(SUM(t.Profit_USD) / COUNT(DISTINCT t.Customer_ID), 2) AS profit_per_customer
FROM beauty_churn.transaction_step4 t
JOIN beauty_churn.customers_step7 c
  ON t.Customer_ID = c.Customer_ID
GROUP BY c.Acquisition_Channel
ORDER BY profit_per_customer;
**Result:**
| Acquisition_Channel | discount_pct | profit_per_customer |
|---|---|---|
| TikTok Flash Sale | 18.2 | 33.79 |
| Instagram Ads | 8.7 | 81.57 |
| Organic & Derma Quiz | 6.0 | 146.11 |
| Friend Referral | 5.4 | 177.24 |
**Takeaway:** TikTok Flash Sale gives away the deepest discounts (18.2% of gross sales, about 3x the rate of Friend Referral) and earns the lowest profit per customer ($33.79). Friend Referral earns $177.24 per customer, roughly 5x more, with the smallest discount (5.4%). Profit per customer rises steadily as the discount rate falls, so channels that rely on heavy discounting attract the least valuable customers.
*Note: Profit per customer is the total profit from all of a customer's orders (lifetime profit) and does not include marketing or ad costs.*

## 4. Insights,Recommendations & limitations
### Insight 1: Retention problem starts at the first purchase

- **Finding:** 49.3% of customers (197 out of 400) bought only once. TikTok Flash Sale alone accounts for about 62% of these one-time buyers (around 123 customers), and Instagram Ads for about 29%. Together, the two paid channels produce roughly 92% of all one-time buyers.
- **Why it matters:** Skincare is a consumable product with a natural refill cycle, so a customer who never reorders is a missed revenue opportunity and a wasted acquisition cost.
- **Recommendation:** Focus retention efforts on paid-channel customers right after their first order, for example a refill reminder timed to the product's usage cycle and a cross-sell offer for a second product.

### Insight 2: Heavy discounting attracts low-value customers

- **Finding:** TikTok Flash Sale has the highest discount rate (18.2% of gross sales), the lowest repeat rate (12.8%), and the lowest profit per customer ($33.79). Friend Referral has the lowest discount (5.4%), a 100% repeat rate, and the highest profit per customer ($177.24), about 5x more.
- **Why it matters:** Customers acquired mainly through discounts tend to leave once the discount is gone. The discount cost is paid up front, but the repeat purchases that would recover it never happen.
- **Recommendation:** Reduce reliance on deep flash-sale discounts. Test smaller discounts or bundle offers on TikTok, and track repeat rate after the test before scaling spend.

### Insight 3: Customer volume does not equal business value

- **Finding:** TikTok brings about 35% of all customers but contributes only about 13% of total profit. Organic & Derma Quiz brings about 24% of customers but about 40% of total profit. (Shares are approximate, calculated as customers x profit per customer.)
- **Why it matters:** Judging channels by new-customer count would push budget toward the channel that creates the least value.
- **Recommendation:** Evaluate channels by profit per customer and repeat rate, not by customer count. Shift part of the budget toward Organic & Derma Quiz and Friend Referral, for example by scaling the quiz and launching a referral reward program.

### Limitations

- Profit does not include marketing or ad costs (not available in the data), so paid channels may be even less profitable than shown.
- Friend Referral has only 35 customers, so its 100% repeat rate should be treated with caution.
- Profit per customer is lifetime profit, so customers acquired earlier have had more time to reorder.
- The dataset is synthetic, so the patterns are cleaner than they would be in real data.
