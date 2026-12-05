# Problem 7: Monthly Trend & Cohort Retention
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

### Query C: Cohort Repeat and Churn Rates by First-Order Month
**Goal:** Check whether customers who joined in later months repeat less or churn more than earlier ones.
```sql
WITH first_orders AS (
  SELECT
    Customer_ID,
    DATE_TRUNC(MIN(Order_Date), MONTH) AS cohort_month
  FROM beauty_churn.transaction_step4
  GROUP BY Customer_ID
)
SELECT
  f.cohort_month,
  COUNT(*) AS customers,
  ROUND(100 * COUNTIF(c.Total_Orders > 1) / COUNT(*), 1) AS pct_repeat,
  ROUND(100 * COUNTIF(c.Customer_Status = 'Churned') / COUNT(*), 1) AS pct_churned,
  ROUND(AVG(c.Total_Orders), 1) AS avg_orders
FROM first_orders f
JOIN beauty_churn.customers_step7 c
  ON f.Customer_ID = c.Customer_ID
GROUP BY f.cohort_month
ORDER BY f.cohort_month;
**How it works:** The first step finds each customer's first-order month (their cohort). Customers are then grouped by cohort, and repeat rate, churn rate, and average orders are calculated for each group.
**Result:**
**Result:**
| cohort_month | customers | pct_repeat | pct_churned | avg_orders |
|---|---|---|---|---|
| 2026-01-01 | 5 | 100.0 | 0.0 | 7.0 |
| 2026-02-01 | 15 | 100.0 | 20.0 | 5.7 |
| 2026-03-01 | 38 | 52.6 | 52.6 | 3.7 |
| 2026-04-01 | 52 | 40.4 | 67.3 | 2.5 |
| 2026-05-01 | 65 | 50.8 | 50.8 | 2.7 |
| 2026-06-01 | 59 | 49.2 | 54.2 | 2.1 |
| 2026-07-01 | 74 | 48.6 | 54.1 | 2.0 |
| 2026-08-01 | 78 | 44.9 | 55.1 | 1.5 |
| 2026-09-01 | 14 | 64.3 | 35.7 | 1.6 |
**Takeaway:** Customer quality did not deteriorate over time. The six largest cohorts (March to August, 38 to 78 customers each) all show repeat rates between 40.4% and 52.6% and churn between 50.8% and 67.3%, with no steady downward trend. The late-year drop in orders therefore does not appear to come from newer customers being weaker than earlier ones. Average orders per customer fall from 7.0 to 1.5 across cohorts, but this mostly reflects how long each cohort has had to reorder.
*Note: The January, February, and September cohorts are very small (5, 15, and 14 customers), and September customers have had little time to reorder, so their rates are not comparable with the others.*

### Query D: New Customers and Channel Mix by Month
**Goal:** Check whether new-customer acquisition slowed down and whether the mix of channels changed.
```sql
WITH first_orders AS (
  SELECT
    Customer_ID,
    DATE_TRUNC(MIN(Order_Date), MONTH) AS cohort_month
  FROM beauty_churn.transaction_step4
  GROUP BY Customer_ID
)
SELECT
  f.cohort_month,
  COUNT(*) AS new_customers,
  COUNTIF(c.Acquisition_Channel = 'TikTok Flash Sale') AS tiktok_customers,
  COUNTIF(c.Acquisition_Channel = 'Instagram Ads') AS instagram_customers,
  COUNTIF(c.Acquisition_Channel = 'Organic & Derma Quiz') AS organic_customers,
  COUNTIF(c.Acquisition_Channel = 'Friend Referral') AS referral_customers,
  ROUND(100 * COUNTIF(c.Acquisition_Channel = 'TikTok Flash Sale') / COUNT(*), 1) AS pct_tiktok
FROM first_orders f
JOIN beauty_churn.customers_step7 c
  ON f.Customer_ID = c.Customer_ID
GROUP BY f.cohort_month
ORDER BY f.cohort_month;
**How it works:** Customers are grouped by their first-order month, and `COUNTIF` counts how many came from each channel. The last column shows the TikTok share of each month's new customers.
**Result:*
| cohort_month | new_customers | tiktok_customers | instagram_customers | organic_customers | referral_customers | pct_tiktok |
|---|---|---|---|---|---|---|
| 2026-01-01 | 5 | 0 | 2 | 2 | 1 | 0.0 |
| 2026-02-01 | 15 | 1 | 3 | 7 | 4 | 6.7 |
| 2026-03-01 | 38 | 12 | 11 | 11 | 4 | 31.6 |
| 2026-04-01 | 52 | 21 | 17 | 12 | 2 | 40.4 |
| 2026-05-01 | 65 | 22 | 16 | 19 | 8 | 33.8 |
| 2026-06-01 | 59 | 22 | 24 | 9 | 4 | 37.3 |
| 2026-07-01 | 74 | 27 | 23 | 19 | 5 | 36.5 |
| 2026-08-01 | 78 | 33 | 25 | 15 | 5 | 42.3 |
| 2026-09-01 | 14 | 3 | 6 | 3 | 2 | 21.4 |
**Takeaway:** New-customer acquisition grew from 5 customers in January to 78 in August, then collapsed to 14 in September (down 82%), and no new customers appear in October or November. The collapse hit every channel at once: TikTok fell from 33 to 3, Instagram Ads from 25 to 6, Organic & Derma Quiz from 15 to 3, and Friend Referral from 5 to 2. Between March and August the channel mix was stable, with TikTok bringing 31.6% to 42.3% of new customers each month.

## 4. Insights  Recommendations & limitations

### Insight 1: The drop is real, and it has two parts
- **Finding:** Adjusted for the number of days, the order rate fell from 5.6 per day in September to 2.5 per day in October, a decline of more than half. Monthly revenue fell from $8,623.65 to $4,537.50 (down 47.4%) and profit from $6,008.65 to $3,177.50 (down 47.1%). Two things happened together: new-customer orders went from 78 in August to 14 in September and zero afterward, and repeat orders fell from 155 in September to 76 in October. November's low total is mostly because the month covers only 8 days.
- **Why it matters:** Comparing raw monthly totals would overstate the drop in November and hide that the problem has two separate causes, a stalled supply of new customers and fewer returning customers.
- **Recommendation:** Report trends to leadership as orders per day, split into new versus repeat customers, rather than raw monthly totals. Treat acquisition and retention as two separate problems with separate owners and fixes.

### Insight 2: New-customer acquisition stopped across every channel
- **Finding:** New customers per month grew from 5 in January to 78 in August, fell to 14 in September, and no new customers appear in October or November. All four channels dropped together between August and September: TikTok from 33 to 3, Instagram Ads from 25 to 6, Organic & Derma Quiz from 15 to 3, and Friend Referral from 5 to 2.
- **Why it matters:** With no new customers, orders depend entirely on returning customers, and this base shrinks over time because about half of customers never reorder (Problem 1). Organic and referral channels falling at the same time as paid channels points to something broader than one campaign decision.
- **Recommendation:** First confirm with the stakeholder or data owner whether acquisition was really paused or whether new customers stopped being recorded after 30 September. If it was a real pause, restart acquisition with quality in mind: favor Organic & Derma Quiz and Friend Referral and avoid rebuilding volume through deep flash-sale discounts (see Problem 1).

### Insight 3: Customer quality did not decline, so the base is shrinking from missing inflow and steady churn
- **Finding:** The six largest cohorts (March to August, 38 to 78 customers each) have repeat rates of 40.4% to 52.6% and churn of 50.8% to 67.3%, with no steady downward trend. The channel mix of new customers was also stable from March to August (TikTok at 31.6% to 42.3%).
- **Why it matters:** The late-year drop does not come from newer customers being weaker. It comes from fewer new customers and the same steady rate of churn among existing ones.
- **Recommendation:** Pair restarting acquisition with the retention actions from earlier problems: reminder timing (Problem 2), gentler onboarding for active products (Problem 3), and getting customers to a second and third order (Problem 4). Track three metrics monthly: orders per day, the new versus repeat split, and repeat rate by cohort.

### Limitations
- November covers only 8 days, so it is not possible to say whether the order rate has recovered.
- The data cannot show why new customers stopped: either acquisition paused or recording ended. There is no marketing spend or campaign data to check.
- Recent cohorts have had less time to reorder, so their repeat and churn rates are not fully comparable with older cohorts. The January, February, and September cohorts are very small (5, 15, and 14 customers).
- With only about 10 months of data and no prior year, seasonal effects cannot be separated from real change.
- Churn status comes from labels in the dataset without a documented rule (see Problem 2).
- The smooth growth followed by an abrupt stop in new customers suggests a synthetic dataset, so real-world patterns would likely look less clean.
