# Problem 6: Monthly Trend & Cohort Retention
> Simulated stakeholder brief on a synthetic dataset.

## 1. Stakeholder Brief
**From:** Head of Growth
**Subject:** Why did orders fall off a cliff?
Hi,
Orders were growing nicely for most of the year, but the October and November numbers look far lower. I can't tell whether customers are really leaving, whether we stopped bringing in new ones, or whether the latest month is just incomplete. I need to explain this to the leadership team. Could you work out what is going on?
Thanks!

## 2. Business Questions
| What the stakeholder said | Measurable question |
|---|---|
| "Orders were growing, then fell" | How did orders, revenue, and profit change month by month, and how much came from new vs repeat customers? |
| "Or the latest month is just incomplete" | Is the late-year drop real once partial months are accounted for? |
| "Customers are really leaving" | Do customers who joined in different months show different repeat and churn rates (cohort view)? |
| "Whether we stopped bringing in new ones" | Did new-customer acquisition slow down, and did the channel mix change? |
### Assumptions
- **Data period:** 5 January to 8 November 2026. November covers only 8 days, so it is not compared with full months directly.
- **New-customer order:** `Order_Sequence = 1`. **Repeat order:** `Order_Sequence > 1`.
- **Cohort month:** the month of a customer's first order.
- **One order per customer per month:** in this data no customer orders twice in the same month, so monthly orders equal monthly active customers.
- **Young cohorts:** recent cohorts have had less time to reorder, so their repeat rates are not directly comparable with older cohorts. Very small cohorts (January: 5, February: 15, September: 14 customers) are read with caution.

## 3. Analysis
> Table paths use placeholders (beauty_churn) for privacy.
### Query A: Monthly Orders, Revenue, and Profit (New vs Repeat)
**Goal:** See the monthly trend and how much of it comes from new versus returning customers.
```sql
SELECT
  FORMAT_DATE('%Y-%m', Order_Date) AS order_month,
  COUNT(*) AS orders,
  COUNTIF(Order_Sequence = 1) AS new_customer_orders,
  COUNTIF(Order_Sequence > 1) AS repeat_orders,
  ROUND(SUM(Net_Revenue_USD), 2) AS net_revenue_usd,
  ROUND(SUM(Profit_USD), 2) AS profit_usd
FROM `beauty_churn.transaction_step4`
GROUP BY order_month
ORDER BY order_month;
**How it works:** `FORMAT_DATE('%Y-%m', ...)` turns each order date into a year-month label, and orders are grouped by it. `COUNTIF` splits the orders into first orders (new customers) and later orders (repeat customers), and `SUM` totals revenue and profit.
**Result:**

| order_month | orders | new_customer_orders | repeat_orders | net_revenue_usd | profit_usd |
|---|---|---|---|---|---|
| 2026-01 | 5 | 5 | 0 | 297.90 | 204.90 |
| 2026-02 | 18 | 15 | 3 | 1,068.30 | 735.30 |
| 2026-03 | 48 | 38 | 10 | 2,451.30 | 1,650.30 |
| 2026-04 | 84 | 52 | 32 | 4,724.85 | 3,239.85 |
| 2026-05 | 108 | 65 | 43 | 5,561.10 | 3,777.10 |
| 2026-06 | 114 | 59 | 55 | 5,982.00 | 4,097.00 |
| 2026-07 | 153 | 74 | 79 | 7,922.75 | 5,429.75 |
| 2026-08 | 184 | 78 | 106 | 8,986.75 | 6,163.75 |
| 2026-09 | 169 | 14 | 155 | 8,623.65 | 6,008.65 |
| 2026-10 | 76 | 0 | 76 | 4,537.50 | 3,177.50 |
| 2026-11 | 24 | 0 | 24 | 1,445.50 | 1,014.50 |
**Takeaway:** Orders grew steadily from 5 in January to a peak of 184 in August, then fell to 169 in September and 76 in October (down 55.0% from September, with revenue down 47.4%). Two things changed at the same time: new-customer orders dropped from 78 in August to 14 in September and then to zero in October and November, and repeat orders fell from 155 in September to 76 in October (down 51.0%). All orders in October and November came from returning customers.
*Note: November covers only 8 days (to 8 November), so its totals should not be compared directly with full months (see Query B).*

### Query B: Is the Late-Year Drop Real? (Orders per Day)
**Goal:** Compare months fairly by converting monthly orders into orders per day, so that the partial month of November does not look like a collapse.
```sql
WITH monthly AS (
  SELECT
    DATE_TRUNC(Order_Date, MONTH) AS month_start,
    COUNT(*) AS orders
  FROM beauty_churn.transaction_step4
  GROUP BY month_start
),
bounds AS (
  SELECT MAX(Order_Date) AS max_date
  FROM beauty_churn.transaction_step4
)
SELECT
  m.month_start,
  m.orders,
  EXTRACT(DAY FROM LEAST(LAST_DAY(m.month_start), b.max_date)) AS days_covered,
  ROUND(m.orders / EXTRACT(DAY FROM LEAST(LAST_DAY(m.month_start), b.max_date)), 1) AS orders_per_day
FROM monthly m
CROSS JOIN bounds b
ORDER BY m.month_start;
**How it works:** The first step counts orders per month. The second finds the latest order date in the data. For each month, `days_covered` is the full month length, except for the last month, where it stops at the latest order date (`LEAST` picks whichever comes first). Dividing orders by days covered gives a fair daily rate.
**Result:**
| month_start | orders | days_covered | orders_per_day |
|---|---|---|---|
| 2026-01-01 | 5 | 31 | 0.2 |
| 2026-02-01 | 18 | 28 | 0.6 |
| 2026-03-01 | 48 | 31 | 1.5 |
| 2026-04-01 | 84 | 30 | 2.8 |
| 2026-05-01 | 108 | 31 | 3.5 |
| 2026-06-01 | 114 | 30 | 3.8 |
| 2026-07-01 | 153 | 31 | 4.9 |
| 2026-08-01 | 184 | 31 | 5.9 |
| 2026-09-01 | 169 | 30 | 5.6 |
| 2026-10-01 | 76 | 31 | 2.5 |
| 2026-11-01 | 24 | 8 | 3.0 |
**Takeaway:** The October drop is real. Adjusted for the number of days, the order rate fell from 5.6 per day in September to 2.5 per day in October, a decline of more than half in a full month of data. November's low total (24 orders) is mostly because the month covers only 8 days; at 3.0 orders per day it is slightly above October's rate, although 8 days is too short to call a recovery.
