# Problem 5: Segment, Skin Concern & Country Differences
> Simulated stakeholder brief on a synthetic dataset.

## 1. Stakeholder Brief
**From:** Head of Growth
**Subject:** Who exactly are we losing?
Hi,
We sell to a mix of customers across the US, UK, Australia, and Germany, with very different skin concerns. I keep hearing that "customers are leaving", but I don't know whether it's a certain type of customer, a certain skin concern, or a certain market. Before we plan next quarter's campaigns, I'd like to know where the problem is concentrated, and why those customers leave. Could you dig into this?
Thanks!

## 2. Business Questions
| What the stakeholder said | Measurable question |
|---|---|
| "A certain type of customer" | Which customer segments churn the most, and how much of total spend do they represent? |
| "A certain skin concern" | How does churn differ by skin concern, and where is skin irritation concentrated? |
| "A certain market" | Does churn differ meaningfully between countries? |
| "Why those customers leave" | What are the churn reasons, and do they differ by segment? |
### Assumptions
- **Segment, skin concern, and country** come from the customers table as given. The rule used to assign `Customer_Segment` is not documented, and some segments look defined by behavior (for example, Promo Hunters never reorder), so segment results partly describe the label itself and are less predictive than they appear.
- **Churned customer:** `Customer_Status = 'Churned'`. At-Risk customers have not churned yet, so churn reasons (Query D) use churned customers only.
- **Value:** measured by `Total_Lifetime_Spend_USD`.
- **Small groups:** country groups have 51 to 157 customers, so small differences between countries are treated with caution.

## 3. Analysis
> Table paths use placeholders (beauty_churn) for privacy.
### Query A: Churn, Repeat Rate, and Spend by Customer Segment
**Goal:** Find which segments churn the most and how much value each one carries.
SQL
SELECT
  Customer_Segment,
  COUNT(*) AS customers,
  ROUND(100 * COUNTIF(Customer_Status = 'Churned') / COUNT(*), 1) AS pct_churned,
  ROUND(100 * COUNTIF(Total_Orders > 1) / COUNT(*), 1) AS pct_repeat,
  ROUND(AVG(Total_Lifetime_Spend_USD), 1) AS avg_lifetime_spend_usd,
  ROUND(100 * SUM(Total_Lifetime_Spend_USD) / SUM(SUM(Total_Lifetime_Spend_USD)) OVER (), 1) AS pct_of_total_spend
FROM beauty_churn.customers_step7
GROUP BY Customer_Segment
ORDER BY pct_churned DESC;
**How it works:** Customers are grouped by segment, then churn rate, repeat rate, and average spend are calculated for each group. `SUM(SUM(...)) OVER ()` is a window function that returns total spend across all segments, so each segment's spend can be shown as a share of the total.
**Result:**
| Customer_Segment | customers | pct_churned | pct_repeat | avg_lifetime_spend_usd | pct_of_total_spend |
|---|---|---|---|---|---|
| Promo Hunter | 135 | 100.0 | 0.0 | 40.2 | 10.5 |
| Acne & Active Trialist | 99 | 75.8 | 37.4 | 80.2 | 15.4 |
| VIP Skincare Enthusiast | 77 | 1.3 | 100.0 | 333.6 | 49.8 |
| Routine Builder | 89 | 0.0 | 100.0 | 141.0 | 24.3 |
**Takeaway:** Spend is highly concentrated: VIP Skincare Enthusiasts are only about 19% of customers but generate 49.8% of total spend ($333.6 per customer), and almost none of them churn (1.3%). At the other end, Promo Hunters (135 customers, the largest segment) all churned, never reordered, and account for only 10.5% of spend. Together, Promo Hunters and Acne & Active Trialists make up 234 of 400 customers (58.5%) but only about 26% of spend.
*Note: Segment labels appear to be defined partly by behavior (for example, Promo Hunters never reorder), so these results describe the segments rather than predict who will churn.*

### Query B: Churn and Skin Irritation by Skin Concern
**Goal:** See whether churn differs by skin concern and where irritation-related churn is concentrated.
SELECT
  Skin_Concern,
  COUNT(*) AS customers,
  COUNTIF(Customer_Status = 'Churned') AS churned_customers,
  ROUND(100 * COUNTIF(Customer_Status = 'Churned') / COUNT(*), 1) AS pct_churned,
  COUNTIF(Churn_Reason = 'Skin Irritation / Purging Reaction') AS irritation_churn,
  ROUND(100 * COUNTIF(Churn_Reason = 'Skin Irritation / Purging Reaction') / COUNT(*), 1) AS pct_irritation_of_customers
FROM beauty_churn.customers_step7
GROUP BY Skin_Concern
ORDER BY pct_churned DESC;
**How it works:** Customers are grouped by skin concern. `COUNTIF` counts churned customers and those whose churn reason is skin irritation, shown as a share of all customers in the group.
**Result:**
| Skin_Concern | customers | churned_customers | pct_churned | irritation_churn | pct_irritation_of_customers |
|---|---|---|---|---|---|
| Acne & Blemish | 130 | 90 | 69.2 | 47 | 36.2 |
| Anti-Aging & Fine Lines | 103 | 56 | 54.4 | 29 | 28.2 |
| Dullness & Dark Spots | 84 | 36 | 42.9 | 0 | 0.0 |
| Dry & Sensitive Barrier | 83 | 29 | 34.9 | 0 | 0.0 |
**Takeaway:** Churn varies widely by skin concern, from 69.2% for Acne & Blemish customers down to 34.9% for Dry & Sensitive Barrier customers. All 76 customers who churned citing skin irritation come from just two concerns, Acne & Blemish (47) and Anti-Aging & Fine Lines (29), while the other two concerns have none. If irritation cases are set aside, churn in these two concerns would be about 33.1% and 26.2%, no higher than the other concerns.

### Query C: Churn and Spend by Country
**Goal:** Check whether any country stands out in churn, repeat rate, or spend.
```sql
SELECT
  Country,
  COUNT(*) AS customers,
  ROUND(100 * COUNTIF(Customer_Status = 'Churned') / COUNT(*), 1) AS pct_churned,
  ROUND(100 * COUNTIF(Total_Orders > 1) / COUNT(*), 1) AS pct_repeat,
  ROUND(AVG(Total_Lifetime_Spend_USD), 1) AS avg_lifetime_spend_usd
FROM beauty_churn.customers_step7
GROUP BY Country
ORDER BY pct_churned DESC;
**How it works:** Customers are grouped by country, and the same churn, repeat, and spend measures are calculated for each, sorted from highest to lowest churn.
**Result:**
| Country | customers | pct_churned | pct_repeat | avg_lifetime_spend_usd |
|---|---|---|---|---|
| Australia | 83 | 56.6 | 48.2 | 116.7 |
| United States | 157 | 52.9 | 49.0 | 126.6 |
| United Kingdom | 109 | 52.3 | 50.5 | 129.4 |
| Germany | 51 | 47.1 | 60.8 | 155.6 |
**Takeaway:** Country does not explain churn. Churn ranges only from 47.1% (Germany) to 56.6% (Australia), and Australia, the US, and the UK sit within about 4 points of each other. Germany looks slightly better on churn, repeat rate (60.8%), and spend ($155.6), but it is the smallest group (51 customers). A simple chi-square test on churn by country found no statistically significant difference (p of about 0.76).
**Method note:** The chi-square test of independence (churned vs not churned, by country) was run outside SQL in Python with `scipy`. The input counts come from this query:
```sql
SELECT
  Country,
  COUNTIF(Customer_Status = 'Churned') AS churned,
  COUNTIF(Customer_Status != 'Churned') AS not_churned
FROM beauty_churn.customers_step7
GROUP BY Country
ORDER BY Country;
```
```python
from scipy.stats import chi2_contingency
# [churned, not churned] per country
table = [
    [47, 36],  # Australia
    [24, 27],  # Germany
    [57, 52],  # United Kingdom
    [83, 74],  # United States
]
chi2, p, dof, expected = chi2_contingency(table)
print(round(chi2, 2), dof, round(p, 2))  # 1.17 3 0.76
```
**Result:** chi-square = 1.17, 3 degrees of freedom, p = 0.76. Since p is well above 0.05, churn differences between countries are not statistically significant.


### Query D: Churn Reasons by Segment
**Goal:** Understand why churned customers leave and whether the reason depends on the segment.
```sql
SELECT
  Customer_Segment,
  Churn_Reason,
  COUNT(*) AS churned_customers,
  ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY Customer_Segment), 1) AS pct_of_segment_churn
FROM beauty_churn.customers_step7
WHERE Customer_Status = 'Churned'
GROUP BY Customer_Segment, Churn_Reason
ORDER BY Customer_Segment, churned_customers DESC;
**How it works:** Only churned customers are kept. They are grouped by segment and churn reason. `SUM(COUNT(*)) OVER (PARTITION BY Customer_Segment)` totals the churned customers inside each segment, so each reason can be shown as a share of its own segment's churn.
**Result:**
| Customer_Segment | Churn_Reason | churned_customers | pct_of_segment_churn |
|---|---|---|---|
| Acne & Active Trialist | Skin Irritation / Purging Reaction | 74 | 98.7 |
| Acne & Active Trialist | Unknown / Unspecified | 1 | 1.3 |
| Promo Hunter | Competitor Promo / Price Sensitive | 65 | 48.1 |
| Promo Hunter | Only Bought for Flash Sale Discount | 35 | 25.9 |
| Promo Hunter | Shipping Cost Too High | 31 | 23.0 |
| Promo Hunter | Unknown / Unspecified | 3 | 2.2 |
| Promo Hunter | Skin Irritation / Purging Reaction | 1 | 0.7 |
| VIP Skincare Enthusiast | Skin Irritation / Purging Reaction | 1 | 100.0 |
**Takeaway:** Churn comes from two very different causes. Acne & Active Trialists leave almost entirely because of skin irritation (74 of 75 churned, or 98.7%), which is a product problem. Promo Hunters leave for commercial reasons: competitor promotions and price sensitivity (48.1%), buying only for the flash-sale discount (25.9%), and shipping cost (23.0%), together 97.0% of their churn (131 of 135). Skin irritation accounts for almost none of the Promo Hunter churn (1 customer).

## 4. Insights  Recommendations & limitations
### Insight 1: Half of all spend comes from about 19% of customers, and they almost never leave
- **Finding:** VIP Skincare Enthusiasts are only about 19% of customers (77 of 400) but generate 49.8% of total spend, at $333.6 per customer, and just 1.3% have churned. Promo Hunters, the largest segment (135 customers), generate only 10.5% of spend at $40.2 per customer.
- **Why it matters:** One lost VIP costs about 8 times more than one lost Promo Hunter. Retention effort should follow customer value, not customer count.
- **Recommendation:** Protect the VIP segment first with loyalty benefits (early access, exclusive offers). Use the refill ratio from Problem 2 to flag VIPs who pass their refill date, so they are contacted before they become At-Risk.

### Insight 2: The two problem segments leave for completely different reasons
- **Finding:** Promo Hunters (135 customers) all churned, and 97.0% of their churn is commercial: competitor promotions and price sensitivity (48.1%), buying only for the flash-sale discount (25.9%), and shipping cost (23.0%). Acne & Active Trialists (99 customers, 75.8% churned) leave almost entirely because of skin irritation (74 of 75 churned, or 98.7%).
- **Why it matters:** One retention playbook cannot fix both. More discounts would not help customers who left because of irritation, and onboarding guidance would not help customers who left because of price.
- **Recommendation:** Treat them separately. For Promo Hunters, stop treating deep-discount acquisition as growth (see Problem 1) and test a free-shipping threshold rather than more discounts. For Acne & Active Trialists, test the gentler onboarding path from Problem 3 (gentle starter, active introduced later, usage guidance).

### Insight 3: Skin concern explains churn through irritation, while country does not
- **Finding:** Churn ranges from 69.2% (Acne & Blemish) to 34.9% (Dry & Sensitive Barrier). All 76 irritation-related churns come from Acne & Blemish (47) and Anti-Aging (29) customers; if they are set aside, churn in those two concerns falls to about 33.1% and 26.2%. By country, churn only ranges from 47.1% to 56.6%, and a simple chi-square test found no significant difference (p of about 0.76).
- **Why it matters:** Differences in churn line up with skin concern and irritation cases, not with where customers live. Country-specific retention campaigns would add cost without addressing the pattern we can see.
- **Recommendation:** Organize retention campaigns around skin concern, with the most care for Acne & Blemish and Anti-Aging customers. Do not build separate campaigns by country for now, and recheck country when there are more customers, since Germany has only 51.

### Limitations
- The rule that assigns `Customer_Segment` is not documented, and segments look partly defined by behavior (for example, Promo Hunters never reorder). Segment results therefore describe the segments but do not predict who will churn.
- Churn reasons are labels in the dataset, not customer survey answers, and skin irritation is only a proxy for actual reactions. A single reason covering 98.7% of a segment is unusually clean.
- Segment, skin concern, and product strength (Problem 3) overlap, and their effects were not separated. Segment by acquisition channel was also not analyzed here.
- Country groups are small (51 to 157 customers), so differences between countries could not be established, and the country spend gap was not tested.
- Spend is lifetime spend, so customers who joined earlier had more time to spend, and it does not include marketing costs.
- The data appears synthetic, so real-world patterns would likely be less clear-cut.

  

