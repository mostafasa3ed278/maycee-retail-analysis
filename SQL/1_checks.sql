USE MayceeRetail;
GO

-- 1) Is line_total = quantity * (price - unit discount)?
SELECT
    COUNT(*) AS item_rows,
    SUM(CASE WHEN line_total = quantity * (unit_price - discount_amount)
             THEN 1 ELSE 0 END) AS matching_rows,
    SUM(CASE WHEN line_total = quantity * (unit_price - discount_amount)
             THEN 0 ELSE 1 END) AS non_matching_rows
FROM dbo.items;

-- 2) Missing values
SELECT
    SUM(CASE WHEN first_name     IS NULL THEN 1 ELSE 0 END) AS first_name,
    SUM(CASE WHEN last_name      IS NULL THEN 1 ELSE 0 END) AS last_name,
    SUM(CASE WHEN email          IS NULL THEN 1 ELSE 0 END) AS email,
    SUM(CASE WHEN phone          IS NULL THEN 1 ELSE 0 END) AS phone,
    SUM(CASE WHEN address        IS NULL THEN 1 ELSE 0 END) AS address,
    SUM(CASE WHEN city           IS NULL THEN 1 ELSE 0 END) AS city,
    SUM(CASE WHEN country        IS NULL THEN 1 ELSE 0 END) AS country,
    SUM(CASE WHEN loyalty_tier   IS NULL THEN 1 ELSE 0 END) AS loyalty_tier,
    SUM(CASE WHEN age_group      IS NULL THEN 1 ELSE 0 END) AS age_group,
    SUM(CASE WHEN income_level   IS NULL THEN 1 ELSE 0 END) AS income_level,
    SUM(CASE WHEN marital_status IS NULL THEN 1 ELSE 0 END) AS marital_status,
    SUM(CASE WHEN created_at     IS NULL THEN 1 ELSE 0 END) AS created_at
FROM dbo.customers;

SELECT
    SUM(CASE WHEN color IS NULL THEN 1 ELSE 0 END) AS color,
    SUM(CASE WHEN size  IS NULL THEN 1 ELSE 0 END) AS size
FROM dbo.products;

SELECT
    (SELECT COUNT(*) FROM dbo.date_dim   WHERE event_tag IS NULL)          AS event_tag,
    (SELECT COUNT(*) FROM dbo.categories WHERE parent_category_id IS NULL) AS parent_category,
    (SELECT COUNT(*) FROM dbo.promotions WHERE applies_to_value IS NULL)   AS applies_to_value,
    (SELECT COUNT(*) FROM dbo.items      WHERE promotion_id IS NULL)       AS promotion_id,
    (SELECT COUNT(*) FROM dbo.returns    WHERE reason_code IS NULL)        AS reason_code;

-- 3) Are the foreign keys enabled and trusted? (0 = yes)
SELECT t.name AS table_name, fk.name AS foreign_key_name,
       fk.is_disabled, fk.is_not_trusted
FROM sys.foreign_keys AS fk
INNER JOIN sys.tables AS t ON t.object_id = fk.parent_object_id
ORDER BY t.name, fk.name;

-- 4) Duplicate IDs (0 = no duplicates)
SELECT
    (SELECT COUNT(*) - COUNT(DISTINCT brand_id)       FROM dbo.brands)       AS brands,
    (SELECT COUNT(*) - COUNT(DISTINCT category_id)    FROM dbo.categories)   AS categories,
    (SELECT COUNT(*) - COUNT(DISTINCT customer_id)    FROM dbo.customers)    AS customers,
    (SELECT COUNT(*) - COUNT(DISTINCT date_id)        FROM dbo.date_dim)     AS date_ids,
    (SELECT COUNT(*) - COUNT(DISTINCT [date])         FROM dbo.date_dim)     AS dates,
    (SELECT COUNT(*) - COUNT(DISTINCT district_id)    FROM dbo.districts)    AS districts,
    (SELECT COUNT(*) - COUNT(DISTINCT item_id)        FROM dbo.items)        AS items,
    (SELECT COUNT(*) - COUNT(DISTINCT product_id)     FROM dbo.products)     AS products,
    (SELECT COUNT(*) - COUNT(DISTINCT sku)            FROM dbo.products)     AS skus,
    (SELECT COUNT(*) - COUNT(DISTINCT promotion_id)   FROM dbo.promotions)   AS promotions,
    (SELECT COUNT(*) - COUNT(DISTINCT region_id)      FROM dbo.regions)      AS regions,
    (SELECT COUNT(*) - COUNT(DISTINCT return_id)      FROM dbo.returns)      AS returns_ids,
    (SELECT COUNT(*) - COUNT(DISTINCT store_id)       FROM dbo.stores)       AS stores,
    (SELECT COUNT(*) - COUNT(DISTINCT supplier_id)    FROM dbo.suppliers)    AS suppliers,
    (SELECT COUNT(*) - COUNT(DISTINCT transaction_id) FROM dbo.transactions) AS transactions;

-- 5) Orphan keys: child rows without a parent (0 = none)
SELECT
    (SELECT COUNT(*) FROM dbo.categories AS c WHERE c.parent_category_id IS NOT NULL
        AND NOT EXISTS (SELECT 1 FROM dbo.categories AS p WHERE p.category_id = c.parent_category_id)) AS category_parent,
    (SELECT COUNT(*) FROM dbo.districts AS c WHERE c.region_id IS NOT NULL
        AND NOT EXISTS (SELECT 1 FROM dbo.regions AS p WHERE p.region_id = c.region_id)) AS district_region,
    (SELECT COUNT(*) FROM dbo.items AS c WHERE c.product_id IS NOT NULL
        AND NOT EXISTS (SELECT 1 FROM dbo.products AS p WHERE p.product_id = c.product_id)) AS item_product,
    (SELECT COUNT(*) FROM dbo.items AS c WHERE c.promotion_id IS NOT NULL
        AND NOT EXISTS (SELECT 1 FROM dbo.promotions AS p WHERE p.promotion_id = c.promotion_id)) AS item_promotion,
    (SELECT COUNT(*) FROM dbo.items AS c WHERE c.transaction_id IS NOT NULL
        AND NOT EXISTS (SELECT 1 FROM dbo.transactions AS p WHERE p.transaction_id = c.transaction_id)) AS item_transaction,
    (SELECT COUNT(*) FROM dbo.products AS c WHERE c.brand_id IS NOT NULL
        AND NOT EXISTS (SELECT 1 FROM dbo.brands AS p WHERE p.brand_id = c.brand_id)) AS product_brand,
    (SELECT COUNT(*) FROM dbo.products AS c WHERE c.category_id IS NOT NULL
        AND NOT EXISTS (SELECT 1 FROM dbo.categories AS p WHERE p.category_id = c.category_id)) AS product_category,
    (SELECT COUNT(*) FROM dbo.products AS c WHERE c.supplier_id IS NOT NULL
        AND NOT EXISTS (SELECT 1 FROM dbo.suppliers AS p WHERE p.supplier_id = c.supplier_id)) AS product_supplier,
    (SELECT COUNT(*) FROM dbo.returns AS c WHERE c.date_id IS NOT NULL
        AND NOT EXISTS (SELECT 1 FROM dbo.date_dim AS p WHERE p.date_id = c.date_id)) AS return_date,
    (SELECT COUNT(*) FROM dbo.returns AS c WHERE c.item_id IS NOT NULL
        AND NOT EXISTS (SELECT 1 FROM dbo.items AS p WHERE p.item_id = c.item_id)) AS return_item,
    (SELECT COUNT(*) FROM dbo.returns AS c WHERE c.transaction_id IS NOT NULL
        AND NOT EXISTS (SELECT 1 FROM dbo.transactions AS p WHERE p.transaction_id = c.transaction_id)) AS return_transaction,
    (SELECT COUNT(*) FROM dbo.stores AS c WHERE c.district_id IS NOT NULL
        AND NOT EXISTS (SELECT 1 FROM dbo.districts AS p WHERE p.district_id = c.district_id)) AS store_district,
    (SELECT COUNT(*) FROM dbo.transactions AS c WHERE c.customer_id IS NOT NULL
        AND NOT EXISTS (SELECT 1 FROM dbo.customers AS p WHERE p.customer_id = c.customer_id)) AS transaction_customer,
    (SELECT COUNT(*) FROM dbo.transactions AS c WHERE c.date_id IS NOT NULL
        AND NOT EXISTS (SELECT 1 FROM dbo.date_dim AS p WHERE p.date_id = c.date_id)) AS transaction_date_key,
    (SELECT COUNT(*) FROM dbo.transactions AS c WHERE c.store_id IS NOT NULL
        AND NOT EXISTS (SELECT 1 FROM dbo.stores AS p WHERE p.store_id = c.store_id)) AS transaction_store;

-- 6) Do the return and its item belong to the same transaction?
SELECT COUNT(*) AS mismatched_rows,
       SUM(r.quantity_returned) AS returned_units,
       SUM(r.refund_amount) AS refunds
FROM dbo.returns AS r
INNER JOIN dbo.items AS i ON i.item_id = r.item_id
WHERE r.transaction_id <> i.transaction_id;

-- 7) Partition date versus return date
SELECT COUNT(*) AS different_rows,
       MIN(DATEDIFF(day, return_date, partition_date)) AS min_days,
       MAX(DATEDIFF(day, return_date, partition_date)) AS max_days,
       SUM(refund_amount) AS refunds
FROM dbo.returns
WHERE partition_date <> return_date;

-- 8) Date consistency (0 = no problem)
SELECT
    (SELECT COUNT(*) FROM dbo.returns
      WHERE date_id <> return_date) AS return_key_mismatch,
    (SELECT COUNT(*) FROM dbo.returns AS r
      INNER JOIN dbo.transactions AS t ON t.transaction_id = r.transaction_id
      WHERE DATEDIFF(day, t.transaction_date, r.return_date) < 0) AS return_before_sale,
    (SELECT COUNT(*) FROM dbo.transactions
      WHERE DATEDIFF(day, date_id, transaction_date) <> 0) AS sale_key_mismatch,
    (SELECT COUNT(*) FROM dbo.items AS i
      INNER JOIN dbo.transactions AS t ON t.transaction_id = i.transaction_id
      WHERE DATEDIFF(day, i.partition_date, t.transaction_date) <> 0) AS item_date_mismatch;

-- 9) Over-returned items
WITH ReturnByItem AS (
    SELECT item_id,
           SUM(quantity_returned) AS returned_qty,
           SUM(refund_amount) AS refunds,
           COUNT(*) AS return_rows
    FROM dbo.returns
    GROUP BY item_id
)
SELECT COUNT(*) AS overreturned_items,
       SUM(r.returned_qty - i.quantity) AS excess_units,
       SUM(r.return_rows) AS return_rows,
       SUM(r.refunds) AS refunds
FROM ReturnByItem AS r
INNER JOIN dbo.items AS i ON i.item_id = r.item_id
WHERE r.returned_qty > i.quantity;

-- 10) Invalid values in items (0 = none)
SELECT
    SUM(CASE WHEN quantity <= 0 THEN 1 ELSE 0 END) AS bad_quantity,
    SUM(CASE WHEN unit_price <= 0 THEN 1 ELSE 0 END) AS bad_price,
    SUM(CASE WHEN cost_unit_price <= 0 THEN 1 ELSE 0 END) AS bad_cost,
    SUM(CASE WHEN discount_amount < 0 THEN 1 ELSE 0 END) AS negative_discount,
    SUM(CASE WHEN discount_amount > unit_price THEN 1 ELSE 0 END) AS discount_above_price,
    SUM(CASE WHEN line_total <= 0 THEN 1 ELSE 0 END) AS bad_line_total,
    SUM(CASE WHEN gross_profit < 0 THEN 1 ELSE 0 END) AS negative_profit
FROM dbo.items;

SELECT
    (SELECT COUNT(*) FROM dbo.transactions WHERE total_amount < 0)    AS negative_total,
    (SELECT COUNT(*) FROM dbo.returns WHERE quantity_returned <= 0)   AS bad_return_qty,
    (SELECT COUNT(*) FROM dbo.returns WHERE refund_amount < 0)        AS negative_refund,
    (SELECT COUNT(*) FROM dbo.promotions WHERE start_date > end_date) AS bad_promo_dates;

-- 11) Does gross_profit = line_total - cost?
SELECT COUNT(*) AS mismatched_rows
FROM dbo.items
WHERE gross_profit <> line_total - quantity * cost_unit_price;

-- 12) Does the transaction total match its items?
WITH ItemTotals AS (
    SELECT transaction_id, SUM(line_total) AS item_sales
    FROM dbo.items
    GROUP BY transaction_id
)
SELECT COUNT(*) AS transactions,
       SUM(CASE WHEN i.transaction_id IS NULL THEN 1 ELSE 0 END) AS without_items,
       SUM(CASE WHEN t.total_amount <> i.item_sales THEN 1 ELSE 0 END) AS mismatched
FROM dbo.transactions AS t
LEFT JOIN ItemTotals AS i ON i.transaction_id = t.transaction_id;

-- 13) Guest share
SELECT
    COUNT(*) AS all_transactions,
    SUM(CASE WHEN customer_id = '00000000-0000-0000-0000-000000000000'
             THEN 1 ELSE 0 END) AS guest_transactions,
    100.0 * SUM(CASE WHEN customer_id = '00000000-0000-0000-0000-000000000000'
             THEN 1 ELSE 0 END) / COUNT(*) AS guest_transaction_pct,
    SUM(total_amount) AS all_amount,
    SUM(CASE WHEN customer_id = '00000000-0000-0000-0000-000000000000'
             THEN total_amount ELSE 0 END) AS guest_amount
FROM dbo.transactions;

-- 14) Effect of returns on gross profit
WITH ReturnByItem AS (
    SELECT item_id,
           SUM(quantity_returned) AS returned_qty,
           SUM(refund_amount) AS refunds
    FROM dbo.returns
    GROUP BY item_id
),
ItemEffect AS (
    SELECT i.gross_profit, i.cost_unit_price, r.refunds,
           CASE WHEN r.returned_qty IS NULL THEN 0
                WHEN r.returned_qty > i.quantity THEN i.quantity
                ELSE r.returned_qty END AS recovered_qty
    FROM dbo.items AS i
    LEFT JOIN ReturnByItem AS r ON r.item_id = i.item_id
)
SELECT SUM(gross_profit) AS profit_before_returns,
       SUM(refunds) AS refunds,
       SUM(gross_profit) - SUM(refunds) AS profit_no_recovery,
       SUM(gross_profit) - SUM(refunds)
           + SUM(recovered_qty * cost_unit_price) AS profit_full_recovery
FROM ItemEffect;

-- 15) One row per key in each view (the two numbers must match)
SELECT COUNT(*) AS rows_count, COUNT(DISTINCT DateKey) AS keys_count FROM dbo.vw_Date;
SELECT COUNT(*) AS rows_count, COUNT(DISTINCT ReturnID) AS keys_count FROM dbo.vw_Returns;
SELECT COUNT(*) AS rows_count, COUNT(DISTINCT ItemID) AS keys_count FROM dbo.vw_Sales;
SELECT COUNT(*) AS rows_count, COUNT(DISTINCT TransactionID) AS keys_count FROM dbo.vw_Transactions;

-- 16) Return totals: raw table versus views
SELECT SUM(quantity_returned) AS units, SUM(refund_amount) AS refunds FROM dbo.returns;
SELECT SUM(ReturnedQuantity) AS units, SUM(RefundAmount) AS refunds FROM dbo.vw_Sales;
SELECT SUM(ReturnedQuantity) AS units, SUM(RefundAmount) AS refunds FROM dbo.vw_Transactions;

-- 17) Value without a promotion or a return reason
SELECT COUNT(*) AS items_without_promotion,
       SUM(line_total) AS sales,
       SUM(quantity * discount_amount) AS discount
FROM dbo.items
WHERE promotion_id IS NULL;

SELECT COUNT(*) AS returns_without_reason, SUM(refund_amount) AS refunds
FROM dbo.returns
WHERE reason_code IS NULL;
GO