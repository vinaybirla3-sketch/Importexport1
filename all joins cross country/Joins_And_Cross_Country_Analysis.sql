USE mydatabaseforPROJECT;
GO

-- 1. INNER JOIN: compare product totals for USA and China
WITH USA_Product AS (
    SELECT product_id, SUM(trade_value_usd) AS usa_value_usd
    FROM Trade_USA GROUP BY product_id
),
China_Product AS (
    SELECT product_id, SUM(trade_value_usd) AS china_value_usd
    FROM Trade_China GROUP BY product_id
)
SELECT u.product_id, u.usa_value_usd, c.china_value_usd
FROM USA_Product u
INNER JOIN China_Product c ON u.product_id = c.product_id
ORDER BY u.usa_value_usd DESC;

-- 2. LEFT JOIN: every USA product, even if China has no matching product
WITH USA_Product AS (
    SELECT product_id, SUM(trade_value_usd) AS usa_value_usd
    FROM Trade_USA GROUP BY product_id
),
China_Product AS (
    SELECT product_id, SUM(trade_value_usd) AS china_value_usd
    FROM Trade_China GROUP BY product_id
)
SELECT u.product_id, u.usa_value_usd, ISNULL(c.china_value_usd, 0) AS china_value_usd
FROM USA_Product u
LEFT JOIN China_Product c ON u.product_id = c.product_id
ORDER BY u.usa_value_usd DESC;

-- 3. RIGHT JOIN: every China product, including unmatched USA products
WITH USA_Product AS (
    SELECT product_id, SUM(trade_value_usd) AS usa_value_usd
    FROM Trade_USA GROUP BY product_id
),
China_Product AS (
    SELECT product_id, SUM(trade_value_usd) AS china_value_usd
    FROM Trade_China GROUP BY product_id
)
SELECT u.product_id AS usa_product, c.product_id AS china_product,
       ISNULL(u.usa_value_usd, 0) AS usa_value_usd, c.china_value_usd
FROM USA_Product u
RIGHT JOIN China_Product c ON u.product_id = c.product_id;

-- 4. FULL OUTER JOIN: all products from USA and China
WITH USA_Product AS (
    SELECT product_id, SUM(trade_value_usd) AS usa_value_usd
    FROM Trade_USA GROUP BY product_id
),
China_Product AS (
    SELECT product_id, SUM(trade_value_usd) AS china_value_usd
    FROM Trade_China GROUP BY product_id
)
SELECT COALESCE(u.product_id, c.product_id) AS product_id,
       ISNULL(u.usa_value_usd, 0)   AS usa_value_usd,
       ISNULL(c.china_value_usd, 0) AS china_value_usd
FROM USA_Product u
FULL OUTER JOIN China_Product c ON u.product_id = c.product_id
ORDER BY product_id;

-- 5. UNION ALL: combine the five country tables into one result
SELECT trade_id, trade_date, country_code, product_id, flow, trade_value_usd FROM Trade_USA
UNION ALL
SELECT trade_id, trade_date, country_code, product_id, flow, trade_value_usd FROM Trade_China
UNION ALL
SELECT trade_id, trade_date, country_code, product_id, flow, trade_value_usd FROM Trade_UAE
UNION ALL
SELECT trade_id, trade_date, country_code, product_id, flow, trade_value_usd FROM Trade_Germany
UNION ALL
SELECT trade_id, trade_date, country_code, product_id, flow, trade_value_usd FROM Trade_Japan;

-- 6. CTE + UNION ALL + GROUP BY: country-wise import/export totals
WITH AllTrade AS (
SELECT country_code, flow, trade_value_usd FROM Trade_USA
UNION ALL
SELECT country_code, flow, trade_value_usd FROM Trade_China
UNION ALL
SELECT country_code, flow, trade_value_usd FROM Trade_UAE
UNION ALL
SELECT country_code, flow, trade_value_usd FROM Trade_Germany
UNION ALL
SELECT country_code, flow, trade_value_usd FROM Trade_Japan
)
SELECT country_code,
       SUM(CASE WHEN flow = 'Import' THEN trade_value_usd ELSE 0 END) AS india_imports_usd,
       SUM(CASE WHEN flow = 'Export' THEN trade_value_usd ELSE 0 END) AS india_exports_usd,
       SUM(CASE WHEN flow = 'Export' THEN trade_value_usd
                WHEN flow = 'Import' THEN -trade_value_usd ELSE 0 END) AS trade_balance_usd
FROM AllTrade
GROUP BY country_code
ORDER BY trade_balance_usd DESC;

-- 7. JOIN across all five countries: product-wise totals (LEFT JOIN chain)
WITH
A AS (SELECT product_id, SUM(trade_value_usd) AS usa_value     FROM Trade_USA     GROUP BY product_id),
B AS (SELECT product_id, SUM(trade_value_usd) AS china_value   FROM Trade_China   GROUP BY product_id),
C AS (SELECT product_id, SUM(trade_value_usd) AS uae_value     FROM Trade_UAE     GROUP BY product_id),
D AS (SELECT product_id, SUM(trade_value_usd) AS germany_value FROM Trade_Germany GROUP BY product_id),
E AS (SELECT product_id, SUM(trade_value_usd) AS japan_value   FROM Trade_Japan   GROUP BY product_id),
AllProducts AS (
    SELECT product_id FROM A
    UNION SELECT product_id FROM B
    UNION SELECT product_id FROM C
    UNION SELECT product_id FROM D
    UNION SELECT product_id FROM E
)
SELECT x.product_id,
       ISNULL(A.usa_value, 0)     AS usa_value_usd,
       ISNULL(B.china_value, 0)   AS china_value_usd,
       ISNULL(C.uae_value, 0)     AS uae_value_usd,
       ISNULL(D.germany_value, 0) AS germany_value_usd,
       ISNULL(E.japan_value, 0)   AS japan_value_usd
FROM AllProducts x
LEFT JOIN A ON x.product_id = A.product_id
LEFT JOIN B ON x.product_id = B.product_id
LEFT JOIN C ON x.product_id = C.product_id
LEFT JOIN D ON x.product_id = D.product_id
LEFT JOIN E ON x.product_id = E.product_id
ORDER BY (ISNULL(A.usa_value, 0) + ISNULL(B.china_value, 0) + ISNULL(C.uae_value, 0)
        + ISNULL(D.germany_value, 0) + ISNULL(E.japan_value, 0)) DESC;

-- 8. SELF JOIN: transactions with the same product and flow and similar value
SELECT t1.trade_id AS trade_1,
       t2.trade_id AS trade_2,
       t1.product_id,
       t1.trade_value_usd AS value_1,
       t2.trade_value_usd AS value_2
FROM Trade_USA t1
INNER JOIN Trade_USA t2
    ON t1.product_id = t2.product_id
   AND t1.trade_id < t2.trade_id
   AND ABS(t1.trade_value_usd - t2.trade_value_usd) < 100000
WHERE t1.flow = t2.flow;

-- 9. CROSS JOIN: every country and flow combination
SELECT countries.country_code, flows.flow
FROM (VALUES ('US'), ('CN'), ('AE'), ('DE'), ('JP')) AS countries(country_code)
CROSS JOIN (VALUES ('Import'), ('Export')) AS flows(flow)
ORDER BY countries.country_code, flows.flow;

-- 10. JOIN + WHERE: products with more than $500,000,000 in combined USA-China trade
WITH USA_Product AS (
    SELECT product_id, SUM(trade_value_usd) AS usa_value
    FROM Trade_USA GROUP BY product_id
),
China_Product AS (
    SELECT product_id, SUM(trade_value_usd) AS china_value
    FROM Trade_China GROUP BY product_id
)
SELECT COALESCE(u.product_id, c.product_id) AS product_id,
       ISNULL(u.usa_value, 0) + ISNULL(c.china_value, 0) AS combined_value_usd
FROM USA_Product u
FULL OUTER JOIN China_Product c ON u.product_id = c.product_id
WHERE ISNULL(u.usa_value, 0) + ISNULL(c.china_value, 0) > 500000000
ORDER BY combined_value_usd DESC;

-- 11. VIEW: one combined table for easy reuse
GO
CREATE OR ALTER VIEW dbo.vw_AllTrade AS
SELECT * FROM Trade_USA
UNION ALL
SELECT * FROM Trade_China
UNION ALL
SELECT * FROM Trade_UAE
UNION ALL
SELECT * FROM Trade_Germany
UNION ALL
SELECT * FROM Trade_Japan;
GO

-- 12. Using the view: top 3 ports per country by value (window function)
WITH PortTotals AS (
    SELECT country_code, ISNULL(port, 'Unknown') AS port, SUM(trade_value_usd) AS total_value_usd
    FROM dbo.vw_AllTrade
    GROUP BY country_code, ISNULL(port, 'Unknown')
),
Ranked AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY country_code ORDER BY total_value_usd DESC) AS rn
    FROM PortTotals
)
SELECT country_code, port, total_value_usd, rn AS rank_in_country
FROM Ranked
WHERE rn <= 3
ORDER BY country_code, rn;

-- 13. Using the view: yearly value per country (pivot with CASE)
SELECT country_code,
       SUM(CASE WHEN YEAR(trade_date) = 2023 THEN trade_value_usd ELSE 0 END) AS y2023,
       SUM(CASE WHEN YEAR(trade_date) = 2024 THEN trade_value_usd ELSE 0 END) AS y2024,
       SUM(CASE WHEN YEAR(trade_date) = 2025 THEN trade_value_usd ELSE 0 END) AS y2025
FROM dbo.vw_AllTrade
GROUP BY country_code;
