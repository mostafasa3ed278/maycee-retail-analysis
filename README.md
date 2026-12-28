# Maycee Retail: Sales, Customers and Store Performance

SQL Server and Power BI analysis of a synthetic Australian retail
dataset (2017-2019).

## Dashboard
![Executive Overview](images/overview.jpg)

![Sales and Profit Drivers](images/drivers.jpg)

![Customers](images/customers.jpg)

![Products and Stores](images/products.jpg)

![Actions](images/actions.jpg)

## Business questions
1. What is driving changes in revenue and profit?
2. Which customers are we losing, and what are they worth?
3. Which products and stores should we grow or fix?

## Data
13 tables, including 164,968 transactions, 420,016 sold items,
3,157 customer records, 342 products and 16 stores.
The data is synthetic and does not describe a real company.

## Tools
SQL Server (MSSQL), Power BI (DAX), VS Code.

## Process
1. Data quality checks: keys, duplicates, missing values, totals.
2. Cleaning through views; raw tables are unchanged.
3. Analysis: revenue drivers, discounts, cohorts, RFM, Pareto,
   category pairs.
4. A five-page Power BI dashboard.

## Key definitions
- Net Revenue = sales - refunds (by return date).
- Gross Profit assumes returned goods are not recovered.
- Guest sales count in revenue, not in customer analysis.
- Existing store = opened on or before 1 January 2017.

## Key findings
- Sales grew 47.9%, all from newer stores (+$18.61M), while the
  three existing stores fell $2.97M.
- The discount rate rose from 2.09% to 8.57%, and gross margin
  fell from 58.98% to 56.23%.
- 790 of 3,139 customers are At Risk or Can't Lose, with $10.43M
  revenue in the last 12 months.
- 134 of 342 products make about 80% of sales.
- No category pair has a lift above 1.

## Recommendations
Review existing stores, test discount limits, test a win-back
offer against a holdout group, and protect stock of top products.

## Limitations
No inventory, store operating costs or targets. At Risk is a
behaviour rule, not confirmed churn. Findings are not causal.

## Files
- SQL/1_checks.sql     data quality checks
- SQL/2_views.sql      cleaning views
- SQL/3_analysis.sql   analysis queries
- MayceeRetail.pbip    Power BI report
- MayceeRetail.pdf     dashboard export
