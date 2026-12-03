# Problem 3: High-Strength Actives, Skin Irritation & Product Profitability
> Simulated stakeholder brief on a synthetic dataset.

## 1. Stakeholder Brief
**From:** Head of Growth
**Subject:** Are our stronger products helping or hurting us?
Hi,
This year we launched a range of stronger active products (retinol, acids, benzoyl peroxide). They are popular with new customers, but support has been hearing about skin reactions, and I suspect some of those customers never come back. I'm not sure whether we should keep pushing these products, and which ones we should lead with when someone buys from us for the first time. Could you take a look?
Thanks!

## 2. Business Questions
| What the stakeholder said | Measurable question |
|---|---|
| "I suspect some of those customers never come back" | Do customers whose first product is high-strength churn more and repeat less than those who start with gentler products? |
| "Support has been hearing about skin reactions" | What share of churned customers left because of skin irritation, and is it concentrated in high-strength products? |
| "Whether we should keep pushing these products" | Are high-strength products less profitable (margin and total profit) than other products? |
| "Which ones we should lead with" | Which first products keep customers best (lowest churn, highest repeat rate and lifetime spend)? |
### Assumptions
- **High-strength product:** `Active_Strength_Level = 'High-Strength Active (Purging Risk)'` (6 products: PROD-13 to PROD-18).
- **First product:** the product in a customer's first order (`First_Product_ID`).
- **Churned customer:** `Customer_Status = 'Churned'`.
- **Skin irritation:** there is no refund, return, or complaint data, so `Churn_Reason = 'Skin Irritation / Purging Reaction'` is used as a **proxy**.
- **Margin:** `Profit_USD / Net_Revenue_USD` (after discount and cost of goods).
- **Small samples:** only 12 to 33 customers started with each individual product, so product-level results are directional, not conclusive.

## 3. Analysis
> Table paths use placeholders (beauty_churn) for privacy.

### Query A: Churn and Repeat Rate by First Product Strength
**Goal:** Check whether starting with a stronger product leads to more churn and fewer repeat purchases.
```sql
SELECT
  p.Active_Strength_Level,
  COUNT(*) AS customers,
  COUNTIF(c.Customer_Status = 'Churned') AS churned_customers,
  ROUND(100 * COUNTIF(c.Customer_Status = 'Churned') / COUNT(*), 1) AS pct_churned,
  ROUND(100 * COUNTIF(c.Total_Orders > 1) / COUNT(*), 1) AS pct_repeat
FROM beauty_churn.customers_step7 c
JOIN beauty_churn.dim_product_step6 p
  ON c.First_Product_ID = p.Product_ID
GROUP BY p.Active_Strength_Level
ORDER BY pct_churned;
**How it works:** Each customer is linked to the strength level of their first product (`JOIN` on `First_Product_ID`). Customers are grouped by that level, and the query counts churned customers and repeat buyers as percentages of each group.
**Result:**
| Active_Strength_Level | customers | churned_customers | pct_churned | pct_repeat |
|---|---|---|---|---|
| Gentle / Barrier Safe | 156 | 46 | 29.5 | 70.5 |
| Moderate Active | 102 | 47 | 46.1 | 53.9 |
| High-Strength Active (Purging Risk) | 142 | 118 | 83.1 | 26.8 |
**Takeaway:** Customers whose first product is a high-strength active churn at 83.1%, nearly 3x the rate of those who start with a gentle product (29.5%), and only 26.8% of them ever buy again compared with 70.5% for gentle starters. Churn rises step by step with product strength (29.5%, 46.1%, 83.1%), and high-strength starters make up a large part of the base (142 of 400 customers, or 35.5%).

### Query B: Skin Irritation as a Churn Reason
**Goal:** Measure how much churn is linked to skin irritation, and in which product group.
```sql
SELECT
  p.Active_Strength_Level,
  COUNT(*) AS customers,
  COUNTIF(c.Customer_Status = 'Churned') AS churned_customers,
  COUNTIF(c.Churn_Reason = 'Skin Irritation / Purging Reaction') AS irritation_churn,
  ROUND(100 * SAFE_DIVIDE(
    COUNTIF(c.Churn_Reason = 'Skin Irritation / Purging Reaction'),
    COUNTIF(c.Customer_Status = 'Churned')), 1) AS pct_of_churned_due_to_irritation,
  ROUND(100 * COUNTIF(c.Churn_Reason = 'Skin Irritation / Purging Reaction') / COUNT(*), 1) AS pct_of_all_customers
FROM beauty_churn.customers_step7 c
JOIN beauty_churn.dim_product_step6 p
  ON c.First_Product_ID = p.Product_ID
GROUP BY p.Active_Strength_Level
ORDER BY irritation_churn DESC;
**How it works:** For each strength level, `COUNTIF` counts customers whose churn reason is skin irritation. This is shown as a share of churned customers and as a share of all customers in the group. `SAFE_DIVIDE` returns NULL instead of an error when a group has zero churned customers.
**Result:**
| Active_Strength_Level | customers | churned_customers | irritation_churn | pct_of_churned_due_to_irritation | pct_of_all_customers |
|---|---|---|---|---|---|
| High-Strength Active (Purging Risk) | 142 | 118 | 76 | 64.4 | 53.5 |
| Moderate Active | 102 | 47 | 0 | 0.0 | 0.0 |
| Gentle / Barrier Safe | 156 | 46 | 0 | 0.0 | 0.0 |
**Takeaway:** All 76 customers who churned because of skin irritation started with a high-strength product, which means 64.4% of churn in that group and 53.5% of all customers who started with it. No customer in the Moderate or Gentle groups left for this reason. The other 42 churned high-strength customers (29.6% of the group) left for other reasons, a rate close to the overall churn of gentle starters (29.5%).

