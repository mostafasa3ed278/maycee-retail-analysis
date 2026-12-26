USE MayceeRetail;
GO

-- Calendar table
CREATE OR ALTER VIEW dbo.vw_Date
AS
SELECT DateKey, FullDate, DayName, WeekNumber, MonthNumber, MonthName,
       QuarterNumber, CalendarYear, FiscalYear, FiscalQuarter,
       IsHoliday, Season, EventTag, YearMonth
FROM dbo.vw_PBI_Date;
GO

-- One row per sold item
CREATE OR ALTER VIEW dbo.vw_Sales
AS
WITH ReturnByItem AS (
    -- Sum returns first so item rows are not repeated
    SELECT item_id,
           SUM(quantity_returned) AS qty,
           SUM(refund_amount) AS refunds,
           COUNT(*) AS cnt
    FROM dbo.returns
    GROUP BY item_id
),
ItemData AS (
    SELECT i.*,
           CASE WHEN r.qty IS NULL THEN 0 ELSE r.qty END AS returned_qty,
           CASE WHEN r.refunds IS NULL THEN 0 ELSE r.refunds END AS refunds,
           CASE WHEN r.cnt IS NULL THEN 0 ELSE r.cnt END AS return_count
    FROM dbo.items AS i
    LEFT JOIN ReturnByItem AS r ON r.item_id = i.item_id
)
SELECT
    i.item_id AS ItemID,
    t.transaction_id AS TransactionID,
    t.date_id AS DateKey,
    t.transaction_date AS TransactionDateTime,
    i.partition_date AS PartitionDate,
    -- The all-zero ID is a guest, not a real customer
    CASE WHEN t.customer_id = '00000000-0000-0000-0000-000000000000'
         THEN NULL ELSE t.customer_id END AS CustomerID,
    CASE WHEN t.customer_id = '00000000-0000-0000-0000-000000000000'
         THEN 1 ELSE 0 END AS IsGuest,
    CASE WHEN t.customer_id = '00000000-0000-0000-0000-000000000000' THEN 'Guest'
         WHEN c.loyalty_tier IS NULL THEN 'Unknown'
         ELSE c.loyalty_tier END AS LoyaltyTier,
    CASE WHEN t.customer_id = '00000000-0000-0000-0000-000000000000' THEN 'Unspecified'
         WHEN c.age_group IS NULL THEN 'Unknown'
         ELSE c.age_group END AS AgeGroup,
    c.income_level AS IncomeLevel,
    c.marital_status AS MaritalStatus,
    t.store_id AS StoreID,
    s.name AS StoreName,
    s.store_type AS StoreType,
    s.city AS StoreCity,
    s.country AS StoreCountry,
    d.district_id AS DistrictID,
    d.name AS DistrictName,
    rg.region_id AS RegionID,
    rg.name AS RegionName,
    rg.country AS RegionCountry,
    t.channel AS SalesChannel,
    t.payment_method AS PaymentMethod,
    t.occasion AS Occasion,
    i.product_id AS ProductID,
    p.sku AS SKU,
    p.name AS ProductName,
    p.category_id AS CategoryID,
    cat.name AS CategoryName,
    p.brand_id AS BrandID,
    b.name AS BrandName,
    p.supplier_id AS SupplierID,
    sup.name AS SupplierName,
    p.color AS ProductColor,
    p.size AS ProductSize,
    i.promotion_id AS PromotionID,
    pr.name AS PromotionName,
    pr.[type] AS PromotionType,
    i.quantity AS Quantity,
    i.unit_price AS UnitPrice,
    i.discount_amount AS UnitDiscountAmount,
    i.cost_unit_price AS UnitCost,
    i.quantity * i.unit_price AS GrossSalesAmount,
    i.quantity * i.discount_amount AS DiscountAmount,
    i.line_total AS SalesAmount,
    i.line_total - i.refunds AS NetRevenueAmount,
    i.quantity * i.cost_unit_price AS CostAmount,
    i.gross_profit AS GrossProfitBeforeReturnsAmount,
    i.gross_profit - i.refunds AS GrossProfitAmount,
    -- Sensitivity: returned cost comes back, up to the sold quantity
    i.gross_profit - i.refunds + i.cost_unit_price *
        CASE WHEN i.returned_qty > i.quantity THEN i.quantity
             ELSE i.returned_qty END AS GrossProfitFullCostRecoverySensitivity,
    i.returned_qty AS ReturnedQuantity,
    i.refunds AS RefundAmount,
    i.return_count AS ReturnCount,
    CASE WHEN i.returned_qty > i.quantity THEN 1 ELSE 0 END AS IsOverReturnedItem,
    CASE WHEN i.returned_qty > i.quantity
         THEN i.returned_qty - i.quantity ELSE 0 END AS ExcessReturnedQuantity
FROM ItemData AS i
LEFT JOIN dbo.transactions AS t ON t.transaction_id = i.transaction_id
LEFT JOIN dbo.customers AS c ON c.customer_id = t.customer_id
LEFT JOIN dbo.stores AS s ON s.store_id = t.store_id
LEFT JOIN dbo.districts AS d ON d.district_id = s.district_id
LEFT JOIN dbo.regions AS rg ON rg.region_id = d.region_id
LEFT JOIN dbo.products AS p ON p.product_id = i.product_id
LEFT JOIN dbo.categories AS cat ON cat.category_id = p.category_id
LEFT JOIN dbo.brands AS b ON b.brand_id = p.brand_id
LEFT JOIN dbo.suppliers AS sup ON sup.supplier_id = p.supplier_id
LEFT JOIN dbo.promotions AS pr ON pr.promotion_id = i.promotion_id;
GO

-- One row per return
CREATE OR ALTER VIEW dbo.vw_Returns
AS
WITH ReturnByItem AS (
    SELECT item_id, SUM(quantity_returned) AS total_qty
    FROM dbo.returns
    GROUP BY item_id
)
SELECT
    r.return_id AS ReturnID,
    r.item_id AS ItemID,
    r.transaction_id AS TransactionID,
    r.return_date AS ReturnDateKey,
    r.return_date AS ReturnDate,
    r.partition_date AS PartitionDate,
    CASE WHEN r.reason_code IS NULL THEN 'Unknown'
         ELSE r.reason_code END AS ReturnReason,
    r.quantity_returned AS ReturnedQuantity,
    r.refund_amount AS RefundAmount,
    i.quantity AS SoldQuantity,
    x.total_qty AS TotalReturnedQuantityForItem,
    CASE WHEN x.total_qty > i.quantity THEN 1 ELSE 0 END AS IsOverReturnedItem,
    CASE WHEN x.total_qty > i.quantity
         THEN x.total_qty - i.quantity ELSE 0 END AS ExcessReturnedQuantityForItem,
    i.product_id AS ProductID,
    p.sku AS SKU,
    p.name AS ProductName,
    p.category_id AS CategoryID,
    cat.name AS CategoryName,
    CASE WHEN t.customer_id = '00000000-0000-0000-0000-000000000000'
         THEN NULL ELSE t.customer_id END AS CustomerID,
    CASE WHEN t.customer_id = '00000000-0000-0000-0000-000000000000'
         THEN 1 ELSE 0 END AS IsGuest,
    t.store_id AS StoreID,
    s.name AS StoreName
FROM dbo.returns AS r
LEFT JOIN dbo.items AS i ON i.item_id = r.item_id
LEFT JOIN ReturnByItem AS x ON x.item_id = r.item_id
LEFT JOIN dbo.products AS p ON p.product_id = i.product_id
LEFT JOIN dbo.categories AS cat ON cat.category_id = p.category_id
LEFT JOIN dbo.transactions AS t ON t.transaction_id = r.transaction_id
LEFT JOIN dbo.stores AS s ON s.store_id = t.store_id;
GO

-- One row per transaction, built from vw_Sales
CREATE OR ALTER VIEW dbo.vw_Transactions
AS
WITH Totals AS (
    SELECT TransactionID,
           COUNT(*) AS ItemLineCount,
           SUM(Quantity) AS UnitsSold,
           SUM(SalesAmount) AS SalesAmount,
           SUM(DiscountAmount) AS DiscountAmount,
           SUM(NetRevenueAmount) AS NetRevenueAmount,
           SUM(GrossProfitBeforeReturnsAmount) AS GrossProfitBeforeReturnsAmount,
           SUM(GrossProfitAmount) AS GrossProfitAmount,
           SUM(GrossProfitFullCostRecoverySensitivity) AS FullRecovery,
           SUM(ReturnedQuantity) AS ReturnedQuantity,
           SUM(RefundAmount) AS RefundAmount,
           SUM(ReturnCount) AS ReturnCount
    FROM dbo.vw_Sales
    GROUP BY TransactionID
)
SELECT
    t.transaction_id AS TransactionID,
    t.date_id AS DateKey,
    t.transaction_date AS TransactionDateTime,
    t.partition_date AS PartitionDate,
    CASE WHEN t.customer_id = '00000000-0000-0000-0000-000000000000'
         THEN NULL ELSE t.customer_id END AS CustomerID,
    CASE WHEN t.customer_id = '00000000-0000-0000-0000-000000000000'
         THEN 1 ELSE 0 END AS IsGuest,
    CASE WHEN t.customer_id = '00000000-0000-0000-0000-000000000000' THEN 'Guest'
         WHEN c.loyalty_tier IS NULL THEN 'Unknown'
         ELSE c.loyalty_tier END AS LoyaltyTier,
    CASE WHEN t.customer_id = '00000000-0000-0000-0000-000000000000' THEN 'Unspecified'
         WHEN c.age_group IS NULL THEN 'Unknown'
         ELSE c.age_group END AS AgeGroup,
    t.store_id AS StoreID,
    s.name AS StoreName,
    s.store_type AS StoreType,
    s.city AS StoreCity,
    t.channel AS SalesChannel,
    t.payment_method AS PaymentMethod,
    t.occasion AS Occasion,
    t.total_amount AS TransactionAmount,
    x.ItemLineCount,
    x.UnitsSold,
    x.SalesAmount,
    x.DiscountAmount,
    x.NetRevenueAmount,
    x.GrossProfitBeforeReturnsAmount,
    x.GrossProfitAmount,
    x.FullRecovery AS GrossProfitFullCostRecoverySensitivity,
    x.ReturnedQuantity,
    x.RefundAmount,
    x.ReturnCount
FROM dbo.transactions AS t
LEFT JOIN Totals AS x ON x.TransactionID = t.transaction_id
LEFT JOIN dbo.customers AS c ON c.customer_id = t.customer_id
LEFT JOIN dbo.stores AS s ON s.store_id = t.store_id;
GO

---CustomerRFM

CREATE OR ALTER VIEW dbo.vw_CustomerRFM
AS
WITH Ref AS (
    SELECT DATEADD(day, 1, MAX(CAST(TransactionDateTime AS date))) AS RefDate
    FROM dbo.vw_Transactions
),
Base AS (
    SELECT
        t.CustomerID,

        DATEDIFF(day, MAX(t.TransactionDateTime), r.RefDate) AS RecencyDays,

        COUNT(*) AS Frequency,

        SUM(t.NetRevenueAmount) AS Monetary,

        SUM(
            CASE
                WHEN t.TransactionDateTime >= DATEADD(month, -12, r.RefDate)
                THEN t.NetRevenueAmount
                ELSE 0
            END
        ) AS Revenue12M

    FROM dbo.vw_Transactions AS t
    CROSS JOIN Ref AS r

    WHERE t.CustomerID IS NOT NULL

    GROUP BY t.CustomerID, r.RefDate
),
Ranked AS (
    SELECT *,
           ROW_NUMBER() OVER (ORDER BY Monetary, CustomerID) AS rn,
           COUNT(*) OVER () AS n
    FROM Base
),
Scored AS (
    SELECT *,
        CASE
            WHEN RecencyDays >= 18 THEN 1
            WHEN RecencyDays >= 11 THEN 2
            WHEN RecencyDays >= 7 THEN 3
            WHEN RecencyDays >= 4 THEN 4
            ELSE 5
        END AS RScore,

        CASE
            WHEN Frequency <= 20 THEN 1
            WHEN Frequency <= 35 THEN 2
            WHEN Frequency <= 46 THEN 3
            WHEN Frequency <= 58 THEN 4
            ELSE 5
        END AS FScore,

        CASE
            WHEN rn <= (n % 5) * (n / 5 + 1)
            THEN (rn - 1) / (n / 5 + 1) + 1
            ELSE n % 5 +
                 (rn - (n % 5) * (n / 5 + 1) - 1) / (n / 5) + 1
        END AS MScore

    FROM Ranked
),
Final AS (
    SELECT *,
           CEILING((FScore + MScore) / 2.0) AS FMScore
    FROM Scored
)
SELECT
    CustomerID,
    RecencyDays,
    Frequency,
    Monetary,
    Revenue12M,
    RScore,
    FScore,
    MScore,
    FMScore,

    CASE
        WHEN RScore >= 4 AND FMScore >= 4 THEN 'Champions'
        WHEN RScore = 3 AND FMScore >= 4 THEN 'Loyal'
        WHEN RScore <= 2 AND FMScore = 5 THEN 'Can''t Lose'
        WHEN RScore <= 2 AND FMScore >= 3 THEN 'At Risk'
        WHEN RScore >= 4 AND FMScore >= 2 THEN 'Potential Loyalists'
        WHEN RScore >= 4 THEN 'Recent Low Value'
        WHEN RScore = 3 THEN 'Need Attention'
        ELSE 'Hibernating'
    END AS Segment

FROM Final;

--cohort
CREATE OR ALTER VIEW dbo.vw_Cohort
AS
WITH FirstBuy AS (
    SELECT CustomerID, MIN(DateKey) AS FirstDate
    FROM dbo.vw_Transactions
    WHERE CustomerID IS NOT NULL
    GROUP BY CustomerID
)
SELECT DISTINCT
       t.CustomerID,
       YEAR(f.FirstDate) AS CohortYear,
       DATEFROMPARTS(YEAR(f.FirstDate), MONTH(f.FirstDate), 1) AS CohortMonth,
       DATEDIFF(month, f.FirstDate, t.DateKey) AS MonthNo
FROM dbo.vw_Transactions AS t
INNER JOIN FirstBuy AS f ON f.CustomerID = t.CustomerID;
GO
----CategoryPairs
CREATE OR ALTER VIEW dbo.vw_CategoryPairs
AS
WITH Basket AS (
    SELECT DISTINCT TransactionID, CategoryName FROM dbo.vw_Sales
),
Cat AS (
    SELECT CategoryName, COUNT(*) AS Baskets
    FROM Basket GROUP BY CategoryName
),
Pairs AS (
    SELECT a.CategoryName AS CategoryA, b.CategoryName AS CategoryB,
           COUNT(*) AS PairCount
    FROM Basket AS a
    INNER JOIN Basket AS b
        ON a.TransactionID = b.TransactionID
       AND a.CategoryName < b.CategoryName
    GROUP BY a.CategoryName, b.CategoryName
)
SELECT p.CategoryA, p.CategoryB, p.PairCount,
       1.0 * p.PairCount
           * (SELECT COUNT(DISTINCT TransactionID) FROM Basket)
           / (1.0 * x.Baskets * y.Baskets) AS Lift
FROM Pairs AS p
INNER JOIN Cat AS x ON x.CategoryName = p.CategoryA
INNER JOIN Cat AS y ON y.CategoryName = p.CategoryB;
GO

-- Check the six totals
SELECT
    (SELECT SUM(SalesAmount) FROM dbo.vw_Sales) AS Sales,
    (SELECT SUM(DiscountAmount) FROM dbo.vw_Sales) AS Discount,
    (SELECT SUM(RefundAmount) FROM dbo.vw_Returns) AS Refunds,
    (SELECT SUM(NetRevenueAmount) FROM dbo.vw_Sales) AS NetRevenue,
    (SELECT SUM(GrossProfitAmount) FROM dbo.vw_Sales) AS GrossProfit,
    (SELECT SUM(GrossProfitFullCostRecoverySensitivity) FROM dbo.vw_Sales) AS FullRecovery;
GO
