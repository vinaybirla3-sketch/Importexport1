
USE mydatabaseforPROJECT;
GO

-- 1. Check the Products table (expect 24 rows)
SELECT COUNT(*) AS products_loaded FROM Products;

-- 2. INNER JOIN: trade with product names (USA)
SELECT t.trade_id, t.trade_date, p.product_name, p.category, t.flow, t.trade_value_usd
FROM Trade_USA t
INNER JOIN Products p ON t.product_id = p.product_id
ORDER BY t.trade_value_usd DESC;

-- 3. Total value by product name across all 5 countries
WITH AllTrade AS (
    SELECT * FROM Trade_USA
    UNION ALL
    SELECT * FROM Trade_China
    UNION ALL
    SELECT * FROM Trade_UAE
    UNION ALL
    SELECT * FROM Trade_Germany
    UNION ALL
    SELECT * FROM Trade_Japan
)
SELECT p.product_name, p.category,
       SUM(a.trade_value_usd) AS total_value_usd,
       RANK() OVER (ORDER BY SUM(a.trade_value_usd) DESC) AS value_rank
FROM AllTrade a
JOIN Products p ON a.product_id = p.product_id
GROUP BY p.product_name, p.category
ORDER BY value_rank;

-- 4. Category-level import/export balance
WITH AllTrade AS (
    SELECT * FROM Trade_USA
    UNION ALL
    SELECT * FROM Trade_China
    UNION ALL
    SELECT * FROM Trade_UAE
    UNION ALL
    SELECT * FROM Trade_Germany
    UNION ALL
    SELECT * FROM Trade_Japan
)
SELECT p.category,
       SUM(CASE WHEN a.flow = 'Export' THEN a.trade_value_usd ELSE 0 END) AS exports_usd,
       SUM(CASE WHEN a.flow = 'Import' THEN a.trade_value_usd ELSE 0 END) AS imports_usd,
       SUM(CASE WHEN a.flow = 'Export' THEN a.trade_value_usd
                WHEN a.flow = 'Import' THEN -a.trade_value_usd ELSE 0 END) AS balance_usd
FROM AllTrade a
JOIN Products p ON a.product_id = p.product_id
GROUP BY p.category
ORDER BY balance_usd DESC;

-- 5. Top product per country
WITH AllTrade AS (
    SELECT * FROM Trade_USA
    UNION ALL
    SELECT * FROM Trade_China
    UNION ALL
    SELECT * FROM Trade_UAE
    UNION ALL
    SELECT * FROM Trade_Germany
    UNION ALL
    SELECT * FROM Trade_Japan
),
CountryProduct AS (
    SELECT a.country_code, p.product_name, SUM(a.trade_value_usd) AS total_value_usd,
           ROW_NUMBER() OVER (PARTITION BY a.country_code ORDER BY SUM(a.trade_value_usd) DESC) AS rn
    FROM AllTrade a
    JOIN Products p ON a.product_id = p.product_id
    GROUP BY a.country_code, p.product_name
)
SELECT country_code, product_name, total_value_usd
FROM CountryProduct
WHERE rn = 1;

-- 6. LEFT JOIN check: products with no trade at all (expect none)
WITH AllTrade AS (
    SELECT * FROM Trade_USA
    UNION ALL
    SELECT * FROM Trade_China
    UNION ALL
    SELECT * FROM Trade_UAE
    UNION ALL
    SELECT * FROM Trade_Germany
    UNION ALL
    SELECT * FROM Trade_Japan
)
SELECT p.product_id, p.product_name
FROM Products p
LEFT JOIN AllTrade a ON p.product_id = a.product_id
WHERE a.trade_id IS NULL;
