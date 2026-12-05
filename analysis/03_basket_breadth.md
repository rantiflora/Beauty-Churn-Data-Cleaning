# Problem 3: Basket Breadth (Routine Depth)
> Simulated stakeholder brief on a synthetic dataset.

## 1. Stakeholder Brief
**From:** Head of Growth
**Subject:** Do customers who build a full routine stick around longer?
Hi,
Our most loyal customers seem to be the ones who buy a bit of everything: a cleanser, a serum, a moisturizer. But most customers I look at buy just one type of product. I'm thinking about pushing routine kits and bundles, but I want to know whether buying more types of products actually makes customers stay, or whether it just looks that way. Could you check?
Thanks!

## 2. Business Questions
| What the stakeholder said | Measurable question |
|---|---|
| "Loyal customers buy a bit of everything" | How do churn, repeat rate, and lifetime spend differ between customers who buy 1, 2, 3, or 4 product categories? |
| "Whether it actually makes customers stay, or just looks that way" | Does the difference remain when customers with the same number of orders are compared? |
| "Most customers buy just one type of product" | When customers reorder, do they stay in the same category or move to a new one? |
| "Routine kits and bundles" | Which first category leads to the lowest churn and the broadest routines? |
### Assumptions
- **Category:** `Product_Category`, with 4 values: Serum, Moisturizer & SPF, Toner, Cleanser.
- **Breadth:** the number of distinct categories a customer bought across all orders.
- **One product per order:** each transaction row is one order with one product, so a customer cannot buy more categories than orders. This means breadth and number of orders move together, which can make breadth look more powerful than it is. Query B controls for this by comparing customers with the same number of orders.
- **Churned customer:** `Customer_Status = 'Churned'`. **Repeat buyer:** `Total_Orders > 1`.
- **Second order:** the order with `Order_Sequence = 2`.

## 3. Analysis
> Table paths use placeholders (beauty_churn) for privacy.

### Query A: Churn, Repeat Rate, and Spend by Number of Categories Bought
**Goal:** See how customer behavior changes as the number of categories bought increases.
```sql
WITH customer_breadth AS (
  SELECT
    Customer_ID,
    COUNT(DISTINCT Product_Category) AS categories_bought
  FROM beauty_churn.transaction_step4
  GROUP BY Customer_ID
)
SELECT
  b.categories_bought,
  COUNT(*) AS customers,
  COUNTIF(c.Customer_Status = 'Churned') AS churned_customers,
  ROUND(100 * COUNTIF(c.Customer_Status = 'Churned') / COUNT(*), 1) AS pct_churned,
  ROUND(100 * COUNTIF(c.Total_Orders > 1) / COUNT(*), 1) AS pct_repeat,
  ROUND(AVG(c.Total_Orders), 1) AS avg_orders,
  ROUND(AVG(c.Total_Lifetime_Spend_USD), 1) AS avg_lifetime_spend_usd
FROM customer_breadth b
JOIN beauty_churn.customers_step7 c
  ON b.Customer_ID = c.Customer_ID
GROUP BY b.categories_bought
ORDER BY b.categories_bought;
**How it works:** The first step (`WITH`) counts the distinct categories each customer bought. The second step joins this to the customers table and groups customers by that count, then calculates churn, repeat rate, average orders, and average lifetime spend for each group.
**Result:**
| categories_bought | customers | churned_customers | pct_churned | pct_repeat | avg_orders | avg_lifetime_spend_usd |
|---|---|---|---|---|---|---|
| 1 | 223 | 201 | 90.1 | 11.7 | 1.2 | 52.9 |
| 2 | 82 | 10 | 12.2 | 100.0 | 3.1 | 168.8 |
| 3 | 67 | 0 | 0.0 | 100.0 | 4.6 | 255.4 |
| 4 | 28 | 0 | 0.0 | 100.0 | 5.8 | 316.4 |
**Takeaway:** More than half of all customers (223 of 400, or 55.8%) bought from only one category, and 90.1% of them churned. Customers who bought 2 categories churned at 12.2%, and none of those who bought 3 or 4 categories churned. Average lifetime spend rises from $52.9 (1 category) to $316.4 (4 categories), about 6x. However, the average number of orders rises at the same time (1.2 to 5.8), so breadth and order count move together and this comparison alone cannot show that breadth itself keeps customers.

### Query B: The Same Comparison at an Equal Number of Orders
**Goal:** Check whether buying more categories makes a difference when customers have placed the same number of orders.
```sql
WITH customer_breadth AS (
  SELECT
    Customer_ID,
    COUNT(DISTINCT Product_Category) AS categories_bought
  FROM beauty_churn.transaction_step4
  GROUP BY Customer_ID
)
SELECT
  c.Total_Orders,
  b.categories_bought,
  COUNT(*) AS customers,
  COUNTIF(c.Customer_Status = 'Churned') AS churned_customers,
  ROUND(100 * COUNTIF(c.Customer_Status = 'Churned') / COUNT(*), 1) AS pct_churned,
  ROUND(AVG(c.Total_Lifetime_Spend_USD), 1) AS avg_lifetime_spend_usd
FROM customer_breadth b
JOIN beauty_churn.customers_step7 c
  ON b.Customer_ID = c.Customer_ID
WHERE c.Total_Orders BETWEEN 2 AND 4
GROUP BY c.Total_Orders, b.categories_bought
ORDER BY c.Total_Orders, b.categories_bought;
**How it works:** Customers are compared only against others with the same number of orders (2, 3, or 4). If breadth really matters, churn and spend should still differ between 1, 2, and 3 categories within the same order count. One-time buyers are excluded because they can only have one category.
**Result:**
| Total_Orders | categories_bought | customers | churned_customers | pct_churned | avg_lifetime_spend_usd |
|---|---|---|---|---|---|
| 2 | 1 | 17 | 4 | 23.5 | 97.1 |
| 2 | 2 | 41 | 10 | 24.4 | 99.8 |
| 3 | 1 | 8 | 0 | 0.0 | 151.4 |
| 3 | 2 | 19 | 0 | 0.0 | 155.7 |
| 3 | 3 | 14 | 0 | 0.0 | 153.2 |
| 4 | 1 | 1 | 0 | 0.0 | 135.5 |
| 4 | 2 | 9 | 0 | 0.0 | 228.2 |
| 4 | 3 | 24 | 0 | 0.0 | 185.8 |
| 4 | 4 | 5 | 0 | 0.0 | 188.9 |
**Takeaway:** Once customers are compared at the same number of orders, the effect of breadth largely disappears. With 2 orders, churn is 23.5% for 1-category customers vs 24.4% for 2-category customers, and average lifetime spend is $97.1 vs $99.8. With 3 orders, nobody churned in any group, and spend is almost identical ($151.4 to $155.7). At 4 orders the groups are too small to compare (1 to 24 customers). Breadth looked powerful in Query A mostly because customers who order more automatically cover more categories.

### Query C: Do Customers Stay in the Same Category on Their Second Order?
**Goal:** Measure how often a second order moves into a category the customer has not bought before.
```sql
WITH customer_breadth AS (
  SELECT
    Customer_ID,
    COUNT(DISTINCT Product_Category) AS categories_bought
  FROM beauty_churn.transaction_step4
  GROUP BY Customer_ID
)
SELECT
  c.Total_Orders,
  b.categories_bought,
  COUNT(*) AS customers,
  COUNTIF(c.Customer_Status = 'Churned') AS churned_customers,
  ROUND(100 * COUNTIF(c.Customer_Status = 'Churned') / COUNT(*), 1) AS pct_churned,
  ROUND(AVG(c.Total_Lifetime_Spend_USD), 1) AS avg_lifetime_spend_usd
FROM customer_breadth b
JOIN beauty_churn.customers_step7 c
  ON b.Customer_ID = c.Customer_ID
WHERE c.Total_Orders BETWEEN 2 AND 4
GROUP BY c.Total_Orders, b.categories_bought
ORDER BY c.Total_Orders, b.categories_bought;
**How it works:** `FIRST_VALUE()` is a window function that attaches each customer's first-order category to all of their orders. The query then keeps only second orders and counts how many are in a different category from the first.
**Result:**
| second_orders | new_category_orders | pct_new_category |
|---|---|---|
| 203 | 140 | 69.0 |
**Takeaway:** Among the 203 customers who placed a second order, 140 (69.0%) bought from a category different from their first purchase, while 31.0% stayed in the same category. Customers who do come back therefore tend to branch out into another product type rather than repeat the same one.
*Note: This covers only customers who reordered (203 of 400), and with just 4 categories available, a new-category purchase is a likely outcome even without deliberate routine-building.*

### Query D: Performance by First Category
**Goal:** Find which first category leads to the lowest churn and the broadest routines.
```sql
WITH customer_summary AS (
  SELECT
    Customer_ID,
    COUNT(DISTINCT Product_Category) AS categories_bought,
    MAX(CASE WHEN Order_Sequence = 1 THEN Product_Category END) AS first_category
  FROM beauty_churn.transaction_step4
  GROUP BY Customer_ID
)
SELECT
  s.first_category,
  COUNT(*) AS customers,
  ROUND(100 * COUNTIF(c.Customer_Status = 'Churned') / COUNT(*), 1) AS pct_churned,
  ROUND(100 * COUNTIF(c.Total_Orders > 1) / COUNT(*), 1) AS pct_repeat,
  ROUND(AVG(s.categories_bought), 2) AS avg_categories_bought,
  ROUND(AVG(c.Total_Lifetime_Spend_USD), 1) AS avg_lifetime_spend_usd
FROM customer_summary s
JOIN beauty_churn.customers_step7 c
  ON s.Customer_ID = c.Customer_ID
GROUP BY s.first_category
ORDER BY pct_churned;
**How it works:** For each customer, the query records the category of their first order (`Order_Sequence = 1`) and how many categories they bought in total. Customers are then grouped by first category to compare churn, repeat rate, breadth, and spend.
**Result:**
| first_category | customers | pct_churned | pct_repeat | avg_categories_bought | avg_lifetime_spend_usd |
|---|---|---|---|---|---|
| Moisturizer & SPF | 106 | 42.5 | 62.3 | 2.06 | 179.2 |
| Cleanser | 53 | 54.7 | 47.2 | 1.68 | 101.6 |
| Serum | 173 | 55.5 | 48.0 | 1.64 | 124.7 |
| Toner | 68 | 60.3 | 42.6 | 1.60 | 83.2 |
**Takeaway:** Customers who start with Moisturizer & SPF have the lowest churn (42.5%), the highest repeat rate (62.3%), the broadest routines (2.06 categories), and the highest average lifetime spend ($179.2). Toner starters do worst (60.3% churn, 42.6% repeat, $83.2 spend). Serum is the most common first category (173 of 400 customers, or 43.3%) but sits in the weaker group, with 55.5% churn.
*Note: Moisturizer & SPF contains three of the four best entry products found in Problem 3 (PROD-06, PROD-04, PROD-01), while Serum and Toner contain most of the high-strength products. Part of the category gap may therefore reflect product strength rather than the category itself. Average categories bought also depends on the number of orders (see Query B).*

## 4. Insights Recommendations & limitations

### Insight 1: Basket breadth looks powerful, but it is mostly an order-count effect
- **Finding:** Customers who bought 1 category churned at 90.1%, while none of those who bought 3 or 4 categories churned, and average lifetime spend rose from $52.9 to $316.4. But average orders rose at the same time (1.2 to 5.8). When customers with the same number of orders are compared, the gap disappears: with 2 orders, churn is 23.5% (1 category) vs 24.4% (2 categories) and spend is $97.1 vs $99.8; with 3 orders, nobody churned and spend is about $151 to $156 in every group.
- **Why it matters:** Each order contains one product, so customers who order more automatically cover more categories. Reading the headline numbers alone would wrongly suggest that selling more categories keeps customers.
- **Recommendation:** Do not justify bundles or routine kits with the headline breadth numbers. If the business wants to try them, run a controlled test (kit offer vs no offer) and measure orders per customer and churn, since this data cannot test a bundle effect.

### Insight 2: The real drop-off is between the second and third order
- **Finding:** Among customers with exactly 2 orders, about 24% churned, while no customer with 3 or more orders churned. Only 203 of 400 customers (50.8%) placed a second order at all.
- **Why it matters:** Retention is decided in the first few orders. Getting customers to a third order matters far more than how many categories they have tried.
- **Recommendation:** Concentrate retention efforts on the second and third order: a timed reminder after the first order (see the timing test in Problem 2) and a follow-up nudge after the second. Measure success by the share of customers reaching a third order.

### Insight 3: Customers who return tend to branch out, and the first category matters
- **Finding:** 69.0% of second orders (140 of 203) went to a category different from the first purchase. Customers who started with Moisturizer & SPF did best (42.5% churn, 62.3% repeat, $179.2 average spend), while Toner starters did worst (60.3% churn, $83.2). Serum is the most common first category (43.3% of customers) but churns at 55.5%.
- **Why it matters:** Many customers enter through a weaker door. Moisturizer & SPF contains three of the four best entry products from Problem 3 (PROD-06, PROD-04, PROD-01), so part of this gap likely reflects gentle product strength rather than the category alone.
- **Recommendation:** Lead new-customer offers with the gentle Moisturizer & SPF products, and steer Serum buyers toward the gentle serum PROD-02 (22.7% churn as a first product in Problem 3) instead of high-strength serums. Use a second-order cross-sell into a different category as the natural next step, since most returning customers do this anyway.

### Limitations
- Each order holds a single product, so breadth can never exceed the number of orders and the two cannot be fully separated. There is no multi-item order or bundle data, so the effect of a bundle cannot be measured.
- All findings are associations, not proof of cause. No experiment was run.
- Groups at equal order counts are small (1 to 41 customers), and the 4-order group is too small to compare.
- The first-category gap is mixed up with product strength (Problem 3), and this was not separated.
- The second-order analysis covers only customers who reordered, and with only 4 categories a new-category purchase is likely even without deliberate routine-building.
- Patterns such as 0% churn at 3+ orders are unusually clean and suggest a synthetic dataset. Churn labels also come with the dataset without a documented rule (see Problem 2).

