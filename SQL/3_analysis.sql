USE MayceeRetail;


-- 1) Yearly sales and profit (returns counted by return date)
WITH SalesByYear AS (
    SELECT d.CalendarYear,
           COUNT(*) AS Orders,
           SUM(t.SalesAmount) AS Sales,
           SUM(t.UnitsSold) AS Units,
           SUM(t.DiscountAmount) AS Discount,
           SUM(t.GrossProfitBeforeReturnsAmount) AS Profit
    FROM dbo.vw_Transactions AS t
    INNER JOIN dbo.vw_Date AS d ON d.DateKey = t.DateKey
    GROUP BY d.CalendarYear
),
ReturnsByYear AS (
    SELECT d.CalendarYear, SUM(r.RefundAmount) AS Refunds
    FROM dbo.vw_Returns AS r
    INNER JOIN dbo.vw_Date AS d ON d.DateKey = r.ReturnDateKey
    GROUP BY d.CalendarYear
)
SELECT s.CalendarYear, s.Orders, s.Sales, s.Units, s.Discount,
       r.Refunds,
       s.Sales / s.Orders AS AvgOrderValue,
       1.0 * s.Units / s.Orders AS UnitsPerOrder,
       s.Sales / s.Units AS AvgUnitPrice,
       s.Sales - r.Refunds AS NetRevenue,
       s.Profit - r.Refunds AS GrossProfit,
       100.0 * (s.Profit - r.Refunds) / (s.Sales - r.Refunds) AS MarginPct,
       100.0 * s.Discount / (s.Sales + s.Discount) AS DiscountPct,
       100.0 * r.Refunds / s.Sales AS RefundPct
FROM SalesByYear AS s
LEFT JOIN ReturnsByYear AS r ON r.CalendarYear = s.CalendarYear
ORDER BY s.CalendarYear;

-- 2) Why did sales change? Orders, basket size, price
WITH Annual AS (
    SELECT d.CalendarYear,
           COUNT(*) AS Orders,
           SUM(t.SalesAmount) AS Sales,
           SUM(t.UnitsSold) AS Units
    FROM dbo.vw_Transactions AS t
    INNER JOIN dbo.vw_Date AS d ON d.DateKey = t.DateKey
    GROUP BY d.CalendarYear
),
WithPrior AS (
    SELECT *,
           LAG(Orders) OVER (ORDER BY CalendarYear) AS PriorOrders,
           LAG(Sales)  OVER (ORDER BY CalendarYear) AS PriorSales,
           LAG(Units)  OVER (ORDER BY CalendarYear) AS PriorUnits
    FROM Annual
),
Bridge AS (
    SELECT CalendarYear,
           Sales - PriorSales AS SalesChange,
           CAST((Orders - PriorOrders) * (PriorSales / PriorOrders)
                AS decimal(19,2)) AS OrdersEffect,
           CAST(Orders * (1.0 * Units / Orders - 1.0 * PriorUnits / PriorOrders)
                * (PriorSales / PriorUnits) AS decimal(19,2)) AS BasketEffect
    FROM WithPrior
    WHERE PriorSales IS NOT NULL
)
SELECT CalendarYear, SalesChange, OrdersEffect, BasketEffect,
       SalesChange - OrdersEffect - BasketEffect AS PriceEffect
FROM Bridge
ORDER BY CalendarYear;

-- 3) Is the price drop from discounts or from price/mix?
WITH Annual AS (
    SELECT d.CalendarYear,
           SUM(s.DiscountAmount) / SUM(s.Quantity) AS DiscountPerUnit,
           SUM(s.SalesAmount) / SUM(s.Quantity) AS PriceAfterDiscount
    FROM dbo.vw_Sales AS s
    INNER JOIN dbo.vw_Date AS d ON d.DateKey = s.DateKey
    GROUP BY d.CalendarYear
)
SELECT p.CalendarYear AS FromYear,
       c.CalendarYear AS ToYear,
       c.PriceAfterDiscount - p.PriceAfterDiscount AS PriceChange,
       p.DiscountPerUnit - c.DiscountPerUnit AS DiscountEffect,
       (c.PriceAfterDiscount - p.PriceAfterDiscount)
         - (p.DiscountPerUnit - c.DiscountPerUnit) AS PriceMixEffect
FROM Annual AS c
INNER JOIN Annual AS p
    ON c.CalendarYear = p.CalendarYear + 1
    OR (c.CalendarYear = 2019 AND p.CalendarYear = 2017)
ORDER BY FromYear, ToYear;

-- 4) Discount growth by promotion name
SELECT CASE WHEN s.PromotionName IS NULL THEN 'No promotion'
            ELSE s.PromotionName END AS Promotion,
       SUM(CASE WHEN d.CalendarYear = 2017 THEN s.DiscountAmount ELSE 0 END) AS Discount2017,
       SUM(CASE WHEN d.CalendarYear = 2019 THEN s.DiscountAmount ELSE 0 END) AS Discount2019,
       100.0 * SUM(CASE WHEN d.CalendarYear = 2019 THEN s.DiscountAmount
                        WHEN d.CalendarYear = 2017 THEN -s.DiscountAmount ELSE 0 END)
       / SUM(SUM(CASE WHEN d.CalendarYear = 2019 THEN s.DiscountAmount
                      WHEN d.CalendarYear = 2017 THEN -s.DiscountAmount ELSE 0 END)) OVER ()
         AS ShareOfGrowthPct
FROM dbo.vw_Sales AS s
INNER JOIN dbo.vw_Date AS d ON d.DateKey = s.DateKey
GROUP BY s.PromotionName
ORDER BY ShareOfGrowthPct DESC;

-- 5) Discount by promotion type, category and store
SELECT s.PromotionType,
       SUM(CASE WHEN d.CalendarYear = 2017 THEN s.DiscountAmount ELSE 0 END) AS Discount2017,
       SUM(CASE WHEN d.CalendarYear = 2019 THEN s.DiscountAmount ELSE 0 END) AS Discount2019
FROM dbo.vw_Sales AS s
INNER JOIN dbo.vw_Date AS d ON d.DateKey = s.DateKey
GROUP BY s.PromotionType
ORDER BY Discount2019 DESC;

SELECT s.CategoryName,
       SUM(CASE WHEN d.CalendarYear = 2017 THEN s.DiscountAmount ELSE 0 END) AS Discount2017,
       SUM(CASE WHEN d.CalendarYear = 2019 THEN s.DiscountAmount ELSE 0 END) AS Discount2019
FROM dbo.vw_Sales AS s
INNER JOIN dbo.vw_Date AS d ON d.DateKey = s.DateKey
GROUP BY s.CategoryName
ORDER BY Discount2019 DESC;

SELECT s.StoreName,
       SUM(CASE WHEN d.CalendarYear = 2017 THEN s.DiscountAmount ELSE 0 END) AS Discount2017,
       SUM(CASE WHEN d.CalendarYear = 2019 THEN s.DiscountAmount ELSE 0 END) AS Discount2019
FROM dbo.vw_Sales AS s
INNER JOIN dbo.vw_Date AS d ON d.DateKey = s.DateKey
GROUP BY s.StoreName
ORDER BY Discount2019 DESC;

-- 6) Channel: share of sales versus share of discount growth
WITH ChannelYear AS (
    SELECT d.CalendarYear, t.SalesChannel,
           SUM(t.SalesAmount) AS Sales,
           SUM(t.DiscountAmount) AS Discount
    FROM dbo.vw_Transactions AS t
    INNER JOIN dbo.vw_Date AS d ON d.DateKey = t.DateKey
    GROUP BY d.CalendarYear, t.SalesChannel
),
Growth AS (
    SELECT SalesChannel,
           SUM(CASE WHEN CalendarYear = 2019 THEN Discount
                    WHEN CalendarYear = 2017 THEN -Discount ELSE 0 END) AS DiscountGrowth
    FROM ChannelYear
    GROUP BY SalesChannel
),
GrowthShare AS (
    SELECT SalesChannel,
           100.0 * DiscountGrowth / SUM(DiscountGrowth) OVER () AS DiscountGrowthPct
    FROM Growth
)
SELECT c.CalendarYear, c.SalesChannel, c.Sales, c.Discount,
       100.0 * c.Sales / SUM(c.Sales) OVER (PARTITION BY c.CalendarYear) AS SalesSharePct,
       g.DiscountGrowthPct
FROM ChannelYear AS c
INNER JOIN GrowthShare AS g ON g.SalesChannel = c.SalesChannel
ORDER BY c.CalendarYear, c.SalesChannel;

USE MayceeRetail;
GO

-- 7) Sales change by store, 2017 to 2019
SELECT s.name AS Store, s.opened_at,
       SUM(CASE WHEN YEAR(t.DateKey) = 2017 THEN t.SalesAmount ELSE 0 END) AS Sales2017,
       SUM(CASE WHEN YEAR(t.DateKey) = 2019 THEN t.SalesAmount ELSE 0 END) AS Sales2019,
       SUM(CASE WHEN YEAR(t.DateKey) = 2019 THEN t.SalesAmount
                WHEN YEAR(t.DateKey) = 2017 THEN -t.SalesAmount ELSE 0 END) AS SalesChange
FROM dbo.vw_Transactions AS t
INNER JOIN dbo.stores AS s ON s.store_id = t.StoreID
GROUP BY s.name, s.opened_at
ORDER BY SalesChange;

-- 8) Existing stores versus new stores
WITH StoreChange AS (
    SELECT t.StoreID,
           SUM(CASE WHEN YEAR(t.DateKey) = 2019 THEN t.SalesAmount
                    WHEN YEAR(t.DateKey) = 2017 THEN -t.SalesAmount ELSE 0 END) AS SalesChange
    FROM dbo.vw_Transactions AS t
    GROUP BY t.StoreID
)
SELECT CASE WHEN s.opened_at <= '20170101' THEN 'Existing' ELSE 'New' END AS StoreGroup,
       COUNT(*) AS Stores,
       SUM(c.SalesChange) AS SalesChange
FROM StoreChange AS c
INNER JOIN dbo.stores AS s ON s.store_id = c.StoreID
GROUP BY CASE WHEN s.opened_at <= '20170101' THEN 'Existing' ELSE 'New' END;

-- 9) Fremantle: orders, basket size or price?
WITH Annual AS (
    SELECT YEAR(DateKey) AS Yr, COUNT(*) AS Orders,
           SUM(SalesAmount) AS Sales, SUM(UnitsSold) AS Units
    FROM dbo.vw_Transactions
    WHERE StoreName = 'Maycee Fremantle'
    GROUP BY YEAR(DateKey)
),
Effects AS (
    SELECT b.Sales - a.Sales AS SalesChange,
           (b.Orders - a.Orders) * (a.Sales / a.Orders) AS OrdersEffect,
           b.Orders * (1.0 * b.Units / b.Orders - 1.0 * a.Units / a.Orders)
               * (a.Sales / a.Units) AS BasketEffect
    FROM Annual AS a
    INNER JOIN Annual AS b ON a.Yr = 2017 AND b.Yr = 2019
)
SELECT SalesChange, OrdersEffect, BasketEffect,
       SalesChange - OrdersEffect - BasketEffect AS PriceEffect
FROM Effects;

-- 10) Fremantle: weakest categories
SELECT TOP (5) CategoryName,
       SUM(CASE WHEN YEAR(DateKey) = 2019 THEN SalesAmount
                WHEN YEAR(DateKey) = 2017 THEN -SalesAmount ELSE 0 END) AS SalesChange
FROM dbo.vw_Sales
WHERE StoreName = 'Maycee Fremantle'
GROUP BY CategoryName
ORDER BY SalesChange;

-- 11) Product ABC classes (80% and 95%)
WITH ProductSales AS (
    SELECT ProductID, SUM(SalesAmount) AS Sales
    FROM dbo.vw_Sales
    GROUP BY ProductID
),
Running AS (
    SELECT ProductID, Sales,
           SUM(Sales) OVER (ORDER BY Sales DESC, ProductID
                            ROWS UNBOUNDED PRECEDING) / SUM(Sales) OVER () AS CumShare
    FROM ProductSales
),
Classes AS (
    SELECT Sales,
           CASE WHEN CumShare <= 0.80 THEN 'A'
                WHEN CumShare <= 0.95 THEN 'B'
                ELSE 'C' END AS ABCClass
    FROM Running
)
SELECT ABCClass, COUNT(*) AS Products, SUM(Sales) AS Sales,
       100.0 * SUM(Sales) / SUM(SUM(Sales)) OVER () AS SharePct
FROM Classes
GROUP BY ABCClass
ORDER BY ABCClass;

-- 12) Declining products
SELECT TOP (10) ProductName,
       SUM(CASE WHEN YEAR(DateKey) = 2019 THEN SalesAmount
                WHEN YEAR(DateKey) = 2017 THEN -SalesAmount ELSE 0 END) AS SalesChange
FROM dbo.vw_Sales
GROUP BY ProductID, ProductName
ORDER BY SalesChange;

-- 13) Product pairs: do any reach 50 transactions?
WITH Basket AS (
    SELECT DISTINCT TransactionID, ProductID FROM dbo.vw_Sales
),
Pairs AS (
    SELECT a.ProductID AS ProductA, b.ProductID AS ProductB, COUNT(*) AS PairCount
    FROM Basket AS a
    INNER JOIN Basket AS b
        ON a.TransactionID = b.TransactionID AND a.ProductID < b.ProductID
    GROUP BY a.ProductID, b.ProductID
)
SELECT COUNT(*) AS Pairs,
       SUM(CASE WHEN PairCount >= 50 THEN 1 ELSE 0 END) AS PairsAtLeast50,
       MAX(PairCount) AS MaxPairCount
FROM Pairs;

-- 14) Category pairs with the highest lift
SELECT TOP (10) CategoryA, CategoryB, PairCount, Lift
FROM dbo.vw_CategoryPairs
ORDER BY Lift DESC;

-- 15) Cohort retention at months 1, 3, 6 and 12
WITH Sizes AS (
    SELECT CohortYear, CohortMonth, COUNT(*) AS Customers
    FROM dbo.vw_Cohort
    WHERE MonthNo = 0
    GROUP BY CohortYear, CohortMonth
),
Months AS (
    SELECT DISTINCT MonthNo FROM dbo.vw_Cohort WHERE MonthNo IN (1, 3, 6, 12)
),
Active AS (
    SELECT CohortMonth, MonthNo, COUNT(*) AS Customers
    FROM dbo.vw_Cohort
    GROUP BY CohortMonth, MonthNo
)
SELECT s.CohortYear, m.MonthNo,
       100.0 * SUM(ISNULL(a.Customers, 0)) / SUM(s.Customers) AS RetentionPct
FROM Sizes AS s
INNER JOIN Months AS m
    ON DATEADD(month, m.MonthNo, s.CohortMonth) <= '20191201'
LEFT JOIN Active AS a
    ON a.CohortMonth = s.CohortMonth AND a.MonthNo = m.MonthNo
GROUP BY s.CohortYear, m.MonthNo
ORDER BY s.CohortYear, m.MonthNo;

-- 16) RFM segments
SELECT Segment, COUNT(*) AS Customers,
       SUM(Monetary) AS TotalRevenue, SUM(Revenue12M) AS Revenue12M
FROM dbo.vw_CustomerRFM
GROUP BY Segment
ORDER BY Revenue12M DESC;

-- 17) Most valuable customers at risk
SELECT TOP (20) c.first_name, c.last_name, r.Segment,
       r.RecencyDays, r.Frequency, r.Revenue12M
FROM dbo.vw_CustomerRFM AS r
INNER JOIN dbo.customers AS c ON c.customer_id = r.CustomerID
WHERE r.Segment IN ('At Risk', 'Can''t Lose')
ORDER BY r.Revenue12M DESC;

-- 18) RFM rule versus "away for twice the usual gap"
WITH Days AS (
    SELECT DISTINCT CustomerID, CAST(TransactionDateTime AS date) AS BuyDate
    FROM dbo.vw_Transactions
    WHERE CustomerID IS NOT NULL
),
Gaps AS (
    SELECT CustomerID,
           DATEDIFF(day, LAG(BuyDate) OVER (PARTITION BY CustomerID ORDER BY BuyDate),
                    BuyDate) AS GapDays
    FROM Days
),
Ranked AS (
    SELECT CustomerID, GapDays,
           ROW_NUMBER() OVER (PARTITION BY CustomerID ORDER BY GapDays) AS rn,
           SUM(1) OVER (PARTITION BY CustomerID) AS cnt
    FROM Gaps
    WHERE GapDays IS NOT NULL
),
Median AS (
    SELECT CustomerID, AVG(1.0 * GapDays) AS MedianGap
    FROM Ranked
    WHERE rn IN ((cnt + 1) / 2, (cnt + 2) / 2)
    GROUP BY CustomerID
),
Flags AS (
    SELECT r.Revenue12M,
           CASE WHEN r.Segment IN ('At Risk', 'Can''t Lose') THEN 1 ELSE 0 END AS RfmRisk,
           CASE WHEN r.RecencyDays > 2 * m.MedianGap THEN 1 ELSE 0 END AS GapRisk
    FROM dbo.vw_CustomerRFM AS r
    LEFT JOIN Median AS m ON m.CustomerID = r.CustomerID
)
SELECT RfmRisk, GapRisk, COUNT(*) AS Customers, SUM(Revenue12M) AS Revenue12M
FROM Flags
GROUP BY RfmRisk, GapRisk
ORDER BY RfmRisk DESC, GapRisk DESC;
