# Beauty-e commerce-churn-analysis
Why do beauty customers stop buying, and which ones are worth winning back?
This project cleans three dirty tables (products, transactions, customers) and
analyzes 7 business problems in SQL (BigQuery). The key finding: [MAIN FINDING
WITH A NUMBER, e.g. "X% of customers never buy a second time, and most of them
come from channel Y"]. The analysis ends with [NUMBER] actionable
recommendations and a Power BI dashboard.

## Tools

- SQL (Google BigQuery)
- GitHub (version control and documentation)

## Repository Structure

```
data/
├── raw/
│   ├── raw_products.csv
│   ├── raw_transactions.csv
│   └── raw_customers.csv
└── clean/
    ├── products_clean.csv
    ├── transactions_clean.csv
    └── customers_clean.csv
sql/
└── numbered .sql files, in the order they were run
```

- `data/raw`: the original dirty tables.
- `data/clean`: the final cleaned tables.
- `sql`: every cleaning step as a numbered file. Each issue follows the same flow:
  **find** the problem, **clean** it into a new table, **validate** the result.

## 1. Flagged Record in Customers

The clean customers table has 20 columns instead of the original 19. The extra column,
`Data_Quality_Flag`, marks the one record that could not be fully resolved:

- **CUST-023:** `Revenue_Lost_or_At_Risk_USD` was 99999 for a customer with a single 19.50 order.
  It was set to NULL and flagged `Outlier removed (original 99999)`.
  All other rows are flagged `OK`.

## 2. Cross-Table Fixes (Products and Transactions)

Two errors could only be resolved by using another table as the reference:

| Record | Issue | Reference table | Fix |
|---|---|---|---|
| PROD-13 (Products) | Retail price (9) below unit cost (14) | Transactions (all 29 orders sold at 52) | Retail price 9 to 52 |
| ORD-5056 (Transactions) | Qty 500, Gross 17000, Net 17000 | Customers (CUST-367: 1 order, lifetime spend 20.25) | Qty 1, Gross 27, Net 20.25 |

## 3. Customer Numbers Corrected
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
