# Problem 2: High-Strength Actives, Skin Irritation & Product Profitability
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

### Query C: Profit and Margin by Product
**Goal:** Check whether high-strength products earn less margin or less total profit than others.
```sql
SELECT
  p.Product_ID,
  p.Product_Name,
  p.Active_Strength_Level,
  COUNT(*) AS orders,
  ROUND(SUM(t.Net_Revenue_USD), 2) AS net_revenue_usd,
  ROUND(SUM(t.Profit_USD), 2) AS total_profit_usd,
  ROUND(100 * SUM(t.Profit_USD) / SUM(t.Net_Revenue_USD), 1) AS margin_pct
FROM beauty_churn.transaction_step4 t
JOIN beauty_churn.dim_product_step6 p
  ON t.Product_ID = p.Product_ID
GROUP BY p.Product_ID, p.Product_Name, p.Active_Strength_Level
ORDER BY total_profit_usd DESC;
**How it works:** Transactions are joined to products so each order carries its product details. For each product, the query sums revenue and profit, then divides profit by revenue to get the margin percentage.
**Result:**
| Product_ID | Product_Name | Active_Strength_Level | orders | net_revenue_usd | total_profit_usd | margin_pct |
|---|---|---|---|---|---|---|
| PROD-06 | Peptide Firming Eye & Neck Cream 30ml | Gentle / Barrier Safe | 91 | 6,996.60 | 4,877.60 | 69.7 |
| PROD-08 | Vitamin C 15% + Ferulic Glow Serum 30ml | Moderate Active | 69 | 4,447.80 | 3,055.80 | 68.7 |
| PROD-12 | Bakuchiol 1% Gentle Retinol Alternative 30ml | Gentle / Barrier Safe | 63 | 3,993.80 | 2,772.80 | 69.4 |
| PROD-02 | Hyaluronic Acid B5 Hydrating Serum 30ml | Gentle / Barrier Safe | 64 | 3,513.60 | 2,451.60 | 69.8 |
| PROD-04 | Ultra-Light Invisible Fluid SPF50+ 50ml | Gentle / Barrier Safe | 79 | 3,462.60 | 2,422.60 | 70.0 |
| PROD-01 | Ceramide Barrier Repair Cream 50ml | Gentle / Barrier Safe | 66 | 3,503.70 | 2,393.70 | 68.3 |
| PROD-07 | Niacinamide 10% + Zinc Pore Refining Serum 30ml | Moderate Active | 77 | 3,360.00 | 2,312.00 | 68.8 |
| PROD-09 | Azelaic Acid 10% Redness Relief Serum 30ml | Moderate Active | 61 | 3,375.75 | 2,305.75 | 68.3 |
| PROD-05 | Squalane + Oat Soothing Milky Toner 150ml | Gentle / Barrier Safe | 77 | 3,191.40 | 2,167.40 | 67.9 |
| PROD-11 | PHA + Kombucha Glow Essence Toner 150ml | Moderate Active | 65 | 3,061.50 | 2,062.50 | 67.4 |
| PROD-13 | Clinical Retinol 1.0% Night Renewal Cream 30ml | High-Strength Active (Purging Risk) | 29 | 2,334.80 | 1,592.80 | 68.2 |
| PROD-03 | Centella Calming Gel Cleanser 150ml | Gentle / Barrier Safe | 60 | 2,214.00 | 1,514.00 | 68.4 |
| PROD-10 | Salicylic Acid 2% BHA Clarifying Cleanser 150ml | Moderate Active | 50 | 1,971.25 | 1,376.25 | 69.8 |
| PROD-18 | Vitamin C 23% Pure L-Ascorbic Suspension 30ml | High-Strength Active (Purging Risk) | 27 | 1,520.20 | 1,052.20 | 69.2 |
| PROD-16 | Adapalene 0.1% Clinical Acne Clearing Gel 30g | High-Strength Active (Purging Risk) | 26 | 1,465.20 | 985.20 | 67.2 |
| PROD-14 | AHA 10% + BHA 2% Exfoliating Acid Toner 150ml | High-Strength Active (Purging Risk) | 29 | 1,204.50 | 826.50 | 68.6 |
| PROD-15 | Glycolic Acid 15% Resurfacing Night Peel 30ml | High-Strength Active (Purging Risk) | 22 | 1,032.00 | 713.00 | 69.1 |
| PROD-17 | Benzoyl Peroxide 5% Intensive Acne Wash 150ml | High-Strength Active (Purging Risk) | 28 | 952.90 | 616.90 | 64.7 |
**Takeaway:** Margins are almost the same across all 18 products (64.7% to 70.0%), so high-strength products are not less profitable per sale. They earn less in total because they are ordered far less: the 6 high-strength products account for 161 of 983 orders (about 27 orders per product, versus about 71 for gentle products) and only about 16% of total profit ($5,787 of $35,499). The top product, PROD-06 (Peptide Firming Eye & Neck Cream), alone earns $4,878, more than all but one of the other groups' combined best sellers.

### Query D: Best Entry Products
**Goal:** Find which first products lead to the lowest churn and the most valuable customers.
```sql
SELECT
  c.First_Product_ID,
  p.Product_Name,
  p.Active_Strength_Level,
  COUNT(*) AS customers,
  ROUND(100 * COUNTIF(c.Customer_Status = 'Churned') / COUNT(*), 1) AS pct_churned,
  ROUND(100 * COUNTIF(c.Total_Orders > 1) / COUNT(*), 1) AS pct_repeat,
  ROUND(AVG(c.Total_Lifetime_Spend_USD), 1) AS avg_lifetime_spend_usd
FROM beauty_churn.customers_step7 c
JOIN beauty_churn.dim_product_step6 p
  ON c.First_Product_ID = p.Product_ID
GROUP BY c.First_Product_ID, p.Product_Name, p.Active_Strength_Level
ORDER BY pct_churned;
**How it works:** Customers are grouped by the product they bought first. For each product, the query calculates churn rate, repeat rate, and average lifetime spend, sorted from the lowest to the highest churn.
**Result:**
| First_Product_ID | Product_Name | Active_Strength_Level | customers | pct_churned | pct_repeat | avg_lifetime_spend_usd |
|---|---|---|---|---|---|---|
| PROD-06 | Peptide Firming Eye & Neck Cream 30ml | Gentle / Barrier Safe | 33 | 21.2 | 78.8 | 223.6 |
| PROD-02 | Hyaluronic Acid B5 Hydrating Serum 30ml | Gentle / Barrier Safe | 22 | 22.7 | 77.3 | 210.0 |
| PROD-04 | Ultra-Light Invisible Fluid SPF50+ 50ml | Gentle / Barrier Safe | 26 | 26.9 | 73.1 | 199.0 |
| PROD-01 | Ceramide Barrier Repair Cream 50ml | Gentle / Barrier Safe | 21 | 28.6 | 71.4 | 187.1 |
| PROD-08 | Vitamin C 15% + Ferulic Glow Serum 30ml | Moderate Active | 30 | 30.0 | 70.0 | 178.8 |
| PROD-03 | Centella Calming Gel Cleanser 150ml | Gentle / Barrier Safe | 16 | 31.3 | 68.8 | 185.5 |
| PROD-12 | Bakuchiol 1% Gentle Retinol Alternative 30ml | Gentle / Barrier Safe | 13 | 38.5 | 61.5 | 113.3 |
| PROD-07 | Niacinamide 10% + Zinc Pore Refining Serum 30ml | Moderate Active | 28 | 39.3 | 60.7 | 148.8 |
| PROD-05 | Squalane + Oat Soothing Milky Toner 150ml | Gentle / Barrier Safe | 25 | 44.0 | 56.0 | 114.4 |
| PROD-10 | Salicylic Acid 2% BHA Clarifying Cleanser 150ml | Moderate Active | 12 | 50.0 | 50.0 | 100.3 |
| PROD-11 | PHA + Kombucha Glow Essence Toner 150ml | Moderate Active | 16 | 56.3 | 43.8 | 71.0 |
| PROD-17 | Benzoyl Peroxide 5% Intensive Acne Wash 150ml | High-Strength Active (Purging Risk) | 25 | 72.0 | 32.0 | 48.5 |
| PROD-15 | Glycolic Acid 15% Resurfacing Night Peel 30ml | High-Strength Active (Purging Risk) | 18 | 72.2 | 38.9 | 79.7 |
| PROD-09 | Azelaic Acid 10% Redness Relief Serum 30ml | Moderate Active | 16 | 75.0 | 25.0 | 71.3 |
| PROD-14 | AHA 10% + BHA 2% Exfoliating Acid Toner 150ml | High-Strength Active (Purging Risk) | 27 | 77.8 | 29.6 | 61.5 |
| PROD-18 | Vitamin C 23% Pure L-Ascorbic Suspension 30ml | High-Strength Active (Purging Risk) | 23 | 87.0 | 21.7 | 72.3 |
| PROD-16 | Adapalene 0.1% Clinical Acne Clearing Gel 30g | High-Strength Active (Purging Risk) | 23 | 91.3 | 17.4 | 74.3 |
| PROD-13 | Clinical Retinol 1.0% Night Renewal Cream 30ml | High-Strength Active (Purging Risk) | 26 | 96.2 | 23.1 | 96.7 |
**Takeaway:** The four best entry products are all gentle: PROD-06, PROD-02, PROD-04, and PROD-01 have churn of 21.2% to 28.6%, repeat rates of 71% to 79%, and average lifetime spend of $187 to $224, led by PROD-06 (21.2% churn, $223.60). All six high-strength products are among the seven worst entry products, with churn of 72.0% to 96.2% and average lifetime spend of only $48.50 to $96.70. The worst is PROD-13 (Clinical Retinol), where 96.2% of customers who started with it churned. Being gentle is not a guarantee, though: PROD-12 and PROD-05 reach 38.5% and 44.0% churn.
*Note: Only 12 to 33 customers started with each product, so product-level results are directional.*

## 4. Insights Recommendations & limitations

### Insight 1: Starting with a high-strength product drives churn, mostly through skin irritation
- **Finding:** Customers whose first product is high-strength churn at 83.1% versus 29.5% for gentle starters, and only 26.8% buy again (70.5% for gentle). All 76 customers who churned citing skin irritation started with a high-strength product, equal to 53.5% of that group. Without these, churn in the group would be about 29.6%, close to the gentle group. These customers are a large share of the base: 142 of 400 (35.5%).
- **Why it matters:** The gap in churn is explained almost entirely by one reason, and it appears right after the first purchase, before a customer has had a chance to build a routine with the brand.
- **Recommendation:** Keep the products, but change how new customers meet them. Test a gentle starter product for new customers, with high-strength actives introduced after the second order, plus usage guidance with the purchase (start slowly, patch test, what purging looks like). Compare 90-day churn and repeat rate against the current approach before rolling out.

### Insight 2: The issue is volume, not margin
- **Finding:** Margins are almost identical across all 18 products (64.7% to 70.0%). The 6 high-strength products earn about 16% of total profit ($5,787 of $35,499) because they get far fewer orders: about 27 orders per product versus about 71 for gentle products.
- **Why it matters:** Removing high-strength products because they look unprofitable would be the wrong fix. They earn the same margin per sale as other products. They lose money in the long run because customers do not come back to reorder.
- **Recommendation:** Do not cut high-strength products on margin grounds. Focus on retention for customers who buy them, and measure their success by repeat orders per customer, not by margin.

### Insight 3: Gentle products are the strongest entry points
- **Finding:** The four best first products are all gentle (PROD-06, PROD-02, PROD-04, PROD-01): churn of 21.2% to 28.6%, repeat rates of 71% to 79%, and average lifetime spend of $187 to $224. PROD-06 (Peptide Firming Eye & Neck Cream) leads, with 21.2% churn and $223.60 average spend. PROD-08 (Vitamin C 15% + Ferulic Serum) is the best non-gentle entry at 30.0% churn. All six high-strength products are among the seven worst entry products, with average spend of only $48.50 to $96.70.
- **Why it matters:** The first product sets the customer's path. Customers who start with a gentle product come back and spend about 2 to 4 times more over their lifetime than those who start with a high-strength one.
- **Recommendation:** Lead new-customer campaigns, welcome offers, and bundles with the top gentle products (PROD-06, PROD-02, PROD-04, PROD-01) and PROD-08 as the active option. Move high-strength products to a second-purchase offer for customers who have already reordered once.

### Limitations
- Skin irritation is measured through `Churn_Reason`, not refunds, returns, or complaints, so it shows customers who churned **citing** irritation, not confirmed reactions.
- The link between starting product and churn is a correlation. Customers who choose high-strength products may differ in skin concern or experience, and this was not controlled for.
- Only 12 to 33 customers started with each product, so product-level results are directional. Group-level results (102 to 156 customers) are more reliable.
- Profit does not include marketing or ad costs, and the `Churned` status labels come with the dataset without a documented rule (see Problem 2).
- The data is unusually clean: zero irritation cases in the gentle and moderate groups and a very narrow margin range suggest a synthetic dataset. Real data would likely show more variation.
