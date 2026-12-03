# Problem 4: Basket Breadth (Routine Depth)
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
| categories_bought | customers | churned_customers | pct_churned | pct_repeat | avg_orders | avg_lifetime_spend_usd |
|---|---|---|---|---|---|---|
| 1 | 223 | 201 | 90.1 | 11.7 | 1.2 | 52.9 |
| 2 | 82 | 10 | 12.2 | 100.0 | 3.1 | 168.8 |
| 3 | 67 | 0 | 0.0 | 100.0 | 4.6 | 255.4 |
| 4 | 28 | 0 | 0.0 | 100.0 | 5.8 | 316.4 |
**Takeaway:** More than half of all customers (223 of 400, or 55.8%) bought from only one category, and 90.1% of them churned. Customers who bought 2 categories churned at 12.2%, and none of those who bought 3 or 4 categories churned. Average lifetime spend rises from $52.9 (1 category) to $316.4 (4 categories), about 6x. However, the average number of orders rises at the same time (1.2 to 5.8), so breadth and order count move together and this comparison alone cannot show that breadth itself keeps customers.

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

