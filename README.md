# Beauty E-commerce Churn Analysis

Why do beauty customers stop buying, and which ones are worth winning back? This project cleans three dirty tables (products, transactions, customers) and analyzes 7 business problems in SQL (BigQuery). The key finding: 49.3% of customers bought only once, and the damage starts at the first purchase: customers whose first product was a high-strength active churned at 83.1%, versus 29.5% for those who started with a gentle product. The analysis ends with 5 prioritized recommendations. A Power BI dashboard is in progress.

## Business Problem

The Head of Growth saw new customers increasing but suspected that many buy once and never return. This project looks at where customers are lost, why they leave, and which of them are worth winning back. Each problem starts from a simulated stakeholder brief.

## Dataset

A synthetic beauty e-commerce dataset with three tables: products (18), transactions (983 orders, 5 January to 8 November 2026), and customers (400). All analysis uses the cleaned tables, with 10 November 2026 as the reference date.

## Tools

- SQL (Google BigQuery)
- GitHub (version control and documentation)
- Power BI (dashboard, in progress)

## Key Findings

1. **Half of customers never return, and channel volume is not channel quality.** 49.3% (197 of 400) bought only once and 52.8% have churned. TikTok Flash Sale brings the most customers (141) but has the lowest repeat rate (12.8%) and profit per customer ($33.79, with an 18.2% discount rate). Friend Referral earns $177.24 per customer, about 5x more (small group: 35).
2. **Customers reorder after about 40 days, whatever the product's refill cycle.** At-Risk customers are still recoverable: 55 of 85 are within 14 days of their refill date, worth about $2,426 in one more order.
3. **High-strength first products drive churn through skin irritation.** Starting with a high-strength active means 83.1% churn vs 29.5% for gentle starters. All 76 customers who churned citing irritation started with one. Margins are the same across products (64.7% to 70.0%), so this is a retention problem, not a margin problem.
4. **Buying more categories looks powerful, but it is mostly an order-count effect.** At equal order counts, the churn gap between 1 and 2 categories disappears (23.5% vs 24.4% at 2 orders).
5. **Value is concentrated, and the two problem segments leave for different reasons.** VIP customers are 19% of the base but 49.8% of spend. Promo Hunters (all churned) leave for commercial reasons (97.0%), while Acne & Active Trialists leave because of skin irritation (98.7%). Country does not explain churn (47.1% to 56.6%, no significant difference).
6. **The late-year drop is real, and it has two causes.** Orders per day fell from 5.6 (September) to 2.5 (October). New customers fell from 78 in August to 14 in September and zero afterward, while cohort quality stayed stable.
7. **The dataset's "revenue at risk" is overstated.** One more order from all At-Risk and Churned customers is worth $13,760, not the $30,543 in the dataset column. Skin irritation alone accounts for 44.0% of churned value.

## Top Recommendations

1. **Shift acquisition budget toward quality.** Stop treating deep-discount acquisition as growth; test a free-shipping threshold instead of more discounts, and scale Organic & Derma Quiz and a Friend Referral reward. Judge channels by profit per customer and repeat rate, not customer count.
2. **Change how new customers meet active products.** Lead with gentle entry products (PROD-06, PROD-02, PROD-04, PROD-01), introduce high-strength actives after the second order, and add usage guidance. A/B test against the current approach.
3. **Protect high-value customers and win back in priority order.** Flag high-value customers who pass their refill date, contact At-Risk customers 0-14 days past refill first, and match the offer to the churn reason (for example, a gentle sample for irritation churn, not a discount).
4. **Test reminders at day 30-35 after an order** and focus retention on getting customers to a third order.
5. **Fix the inflow and the reporting.** Confirm why new-customer acquisition stopped after September, build retention campaigns around skin concern (not country), report trends as orders per day (new vs repeat), and get the revenue-at-risk column documented before using it.

## Analysis Overview

| # | Problem | Question answered |
|---|---|---|
| 1 | Acquisition quality | Which channels bring customers who come back? |
| 2 | Refill cycle | When do customers reorder, and who can still be recovered? |
| 3 | Product strength & irritation | Do high-strength products hurt retention or profit? |
| 4 | Basket breadth | Do customers who buy more categories stay longer? |
| 5 | Segment, skin concern & country | Who exactly are we losing? |
| 6 | Monthly trend & cohorts | Why did orders fall in October? |
| 7 | Revenue at risk & win-back | How much is at stake, and who should be contacted first? |

## Limitations

- The dataset is synthetic, so patterns are cleaner than real data.
- Profit excludes marketing costs, and "value at stake" is one average order per customer, so it is an upper bound, not a forecast.
- Churn status, churn reasons, and customer segments are dataset labels without documented rules. Segments look partly defined by behavior, and skin irritation is a proxy, not confirmed reactions.
- Findings are associations, not proven causes, and product-level samples are small (12 to 33 customers per first product).

## Repository Structure

```
analysis/   7 numbered .md files, one per business problem
data/
├── raw/    original dirty tables (3 CSV)
└── clean/  final cleaned tables (3 CSV)
sql/        numbered .sql files, in the order they were run
```

- `analysis`: for each problem, the stakeholder brief, business questions, assumptions, SQL, results, insights, recommendations, and limitations.
- `sql`: every cleaning step as a numbered file. Each issue follows the same flow: **find** the problem, **clean** it into a new table, **validate** the result.

## Data Cleaning Decisions

Cases where values were changed or flagged, each with its evidence.

<details>
<summary>Show cleaning decisions</summary>

### Flagged record (customers)

The clean customers table has 20 columns instead of the original 19. The extra column, `Data_Quality_Flag`, marks the one record that could not be fully resolved:

- **CUST-023:** `Revenue_Lost_or_At_Risk_USD` was 99999 for a customer with a single 19.50 order. It was set to NULL and flagged `Outlier removed (original 99999)`. Because it is NULL, it is left out of revenue-at-risk totals. All other rows are flagged `OK`.

### Cross-table fixes (products and transactions)

Two errors could only be resolved by using another table as the reference:

| Record | Issue | Reference table | Fix |
|---|---|---|---|
| PROD-13 (Products) | Retail price (9) below unit cost (14) | Transactions (all 29 orders sold at 52) | Retail price 9 to 52 |
| ORD-5056 (Transactions) | Qty 500, Gross 17000, Net 17000 | Customers (CUST-367: 1 order, lifetime spend 20.25) | Qty 1, Gross 27, Net 20.25 |

### Customer numbers corrected

These are the customer values that were actually changed because they would distort analysis results and business decisions, such as recency (days since last order), lifetime spend, and revenue lost or at risk.

| Customer | Column | Before | After | Evidence |
|---|---|---|---|---|
| CUST-011 | Last_Order_Date | 2027-02-15 | 2026-03-26 | Transactions: only order on 2026-03-26 |
| CUST-011 | Days_Since_Last_Order | -97 | 229 | Recalculated from 2026-11-10 |
| CUST-034 | Last_Order_Date | 2026-12-25 | 2026-05-29 | Transactions: last order on 2026-05-29 |
| CUST-034 | Days_Since_Last_Order | -45 | 165 | Recalculated from 2026-11-10 |
| CUST-089 | Days_Since_Last_Order | -12 | 68 | Date (2026-09-03) was valid, only the days were wrong |
| CUST-051 | Total_Lifetime_Spend_USD | -120.00 | 225.90 | Transactions: sum of its 5 orders |
| CUST-006 | Revenue_Lost_or_At_Risk_USD | -450.00 | 0 | Active customer, so nothing is lost or at risk |

Days since last order are calculated from the dataset reference date, 2026-11-10.

</details>

## Contact

[Your Name](LINK_LINKEDIN_KAMU)
