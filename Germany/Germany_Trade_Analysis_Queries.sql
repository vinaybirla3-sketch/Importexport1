USE mydatabaseforPROJECT;
GO

-- 1. SELECT: inspect all records
SELECT TOP (20) *
FROM Trade_Germany;

-- 2. SELECT specific columns + WHERE: imports only
SELECT trade_id, trade_date, product_id,
       quantity, unit_price_usd, trade_value_usd
FROM Trade_Germany
WHERE flow = 'Import';

-- 3. DISTINCT: find unique products, ports and transport modes
SELECT DISTINCT product_id
FROM Trade_Germany
ORDER BY product_id;

SELECT DISTINCT port
FROM Trade_Germany
ORDER BY port;

SELECT DISTINCT transport_mode
FROM Trade_Germany
ORDER BY transport_mode;

-- 4. Comparison operators + AND / OR / BETWEEN / IN / LIKE
SELECT trade_id, trade_date, product_id, port, trade_value_usd
FROM Trade_Germany
WHERE trade_value_usd >= 1000000
  AND trade_date BETWEEN '2023-01-01' AND '2025-12-31'
  AND port IN ('Chennai', 'Mundra', 'JNPT Mumbai');

SELECT trade_id, product_id, port, transport_mode
FROM Trade_Germany
WHERE port LIKE '%Air Cargo%'
   OR port LIKE 'Visakha%';

-- 5. ORDER BY: largest trade transactions first
SELECT trade_id, flow, product_id, trade_value_usd
FROM Trade_Germany
ORDER BY trade_value_usd DESC, trade_date DESC;

-- 6. Aggregate functions: COUNT, SUM, AVG, MIN, MAX
SELECT
    COUNT(*)             AS transaction_count,
    SUM(trade_value_usd) AS total_trade_value_usd,
    AVG(trade_value_usd) AS average_transaction_value_usd,
    MIN(trade_value_usd) AS minimum_transaction_value_usd,
    MAX(trade_value_usd) AS maximum_transaction_value_usd,
    SUM(quantity)        AS total_quantity
FROM Trade_Germany;

-- 7. GROUP BY: import vs export totals
SELECT flow,
       COUNT(*)             AS transactions,
       SUM(trade_value_usd) AS total_value_usd,
       AVG(trade_value_usd) AS average_value_usd
FROM Trade_Germany
GROUP BY flow
ORDER BY total_value_usd DESC;

-- 8. GROUP BY multiple columns: product and flow
SELECT product_id, flow,
       COUNT(*)             AS transactions,
       SUM(trade_value_usd) AS total_value_usd
FROM Trade_Germany
GROUP BY product_id, flow
ORDER BY product_id, total_value_usd DESC;

-- 9. HAVING: products with at least 5 transactions and value over $100,000,000
SELECT product_id,
       COUNT(*)             AS transactions,
       SUM(trade_value_usd) AS total_value_usd
FROM Trade_Germany
GROUP BY product_id
HAVING COUNT(*) >= 5
   AND SUM(trade_value_usd) > 100000000
ORDER BY total_value_usd DESC;

-- 10. CASE WHEN: classify transaction size
SELECT trade_id, flow, trade_value_usd,
       CASE
           WHEN trade_value_usd >= 100000000 THEN 'High Value'
           WHEN trade_value_usd >= 10000000  THEN 'Medium Value'
           ELSE 'Low Value'
       END AS transaction_band
FROM Trade_Germany;

-- 11. Calculated columns: customs duty amount and total landed value
SELECT trade_id, flow, trade_value_usd, customs_duty_pct,
       quantity * unit_price_usd AS recalculated_value_usd,
       trade_value_usd * ISNULL(customs_duty_pct, 0) / 100.0 AS customs_duty_usd,
       trade_value_usd + trade_value_usd * ISNULL(customs_duty_pct, 0) / 100.0
           AS value_including_duty_usd
FROM Trade_Germany;

-- 12. Date functions: YEAR, MONTH, DATENAME, DATEPART, EOMONTH, DATEDIFF
SELECT trade_id, trade_date,
       YEAR(trade_date)                  AS trade_year,
       MONTH(trade_date)                 AS trade_month,
       DATENAME(MONTH, trade_date)       AS month_name,
       DATEPART(QUARTER, trade_date)     AS trade_quarter,
       EOMONTH(trade_date)               AS month_end_date,
       DATEDIFF(DAY, trade_date, GETDATE()) AS days_since_trade,
       DATEADD(DAY, 30, trade_date)      AS date_after_30_days
FROM Trade_Germany;

-- 13. Monthly trend using date functions
SELECT YEAR(trade_date)  AS trade_year,
       MONTH(trade_date) AS trade_month,
       DATENAME(MONTH, trade_date) AS month_name,
       flow,
       COUNT(*)             AS transactions,
       SUM(trade_value_usd) AS monthly_trade_value_usd
FROM Trade_Germany
GROUP BY YEAR(trade_date), MONTH(trade_date),
         DATENAME(MONTH, trade_date), flow
ORDER BY trade_year, trade_month, flow;

-- 14. DATEFROMPARTS and filtering by year
SELECT trade_id, trade_date, trade_value_usd
FROM Trade_Germany
WHERE trade_date >= DATEFROMPARTS(2025, 1, 1)
  AND trade_date <  DATEFROMPARTS(2026, 1, 1);

-- 15. CTE: product-level import/export totals
WITH ProductTrade AS (
    SELECT product_id,
           SUM(CASE WHEN flow = 'Import' THEN trade_value_usd ELSE 0 END) AS import_value,
           SUM(CASE WHEN flow = 'Export' THEN trade_value_usd ELSE 0 END) AS export_value,
           COUNT(*) AS transaction_count
    FROM Trade_Germany
    GROUP BY product_id
)
SELECT product_id, import_value, export_value,
       export_value - import_value AS net_trade_value,
       transaction_count
FROM ProductTrade
ORDER BY net_trade_value DESC;

-- 16. CTE: month-over-month change
WITH MonthlyTrade AS (
    SELECT DATEFROMPARTS(YEAR(trade_date), MONTH(trade_date), 1) AS month_start,
           SUM(trade_value_usd) AS monthly_value
    FROM Trade_Germany
    GROUP BY DATEFROMPARTS(YEAR(trade_date), MONTH(trade_date), 1)
)
SELECT month_start, monthly_value,
       LAG(monthly_value) OVER (ORDER BY month_start) AS previous_month_value,
       monthly_value - LAG(monthly_value) OVER (ORDER BY month_start) AS change_from_previous_month
FROM MonthlyTrade
ORDER BY month_start;

-- 17. Temporary table using SELECT INTO (#temp table)
DROP TABLE IF EXISTS #TradeSummary;

SELECT flow, product_id,
       COUNT(*)             AS transaction_count,
       SUM(trade_value_usd) AS total_value_usd,
       AVG(trade_value_usd) AS average_value_usd
INTO #TradeSummary
FROM Trade_Germany
GROUP BY flow, product_id;

SELECT *
FROM #TradeSummary
ORDER BY total_value_usd DESC;

-- 18. Subquery: transactions greater than the overall average
SELECT trade_id, product_id, trade_value_usd
FROM Trade_Germany
WHERE trade_value_usd > (
    SELECT AVG(trade_value_usd)
    FROM Trade_Germany
)
ORDER BY trade_value_usd DESC;

-- 19. Window functions: rank products by total value
WITH ProductTotals AS (
    SELECT product_id,
           SUM(trade_value_usd) AS total_value_usd
    FROM Trade_Germany
    GROUP BY product_id
)
SELECT product_id, total_value_usd,
       RANK()       OVER (ORDER BY total_value_usd DESC) AS value_rank,
       DENSE_RANK() OVER (ORDER BY total_value_usd DESC) AS dense_value_rank,
       SUM(total_value_usd) OVER ()                      AS all_product_value
FROM ProductTotals
ORDER BY value_rank;

-- 20. String functions: UPPER, LOWER, LEN, LEFT, CONCAT, TRIM
SELECT trade_id,
       UPPER(transport_mode)               AS transport_upper,
       LOWER(port)                         AS port_lower,
       LEN(port)                           AS port_name_length,
       LEFT(port, 3)                       AS port_prefix,
       CONCAT(country_code, ' - ', flow)   AS country_flow,
       TRIM(port)                          AS clean_port
FROM Trade_Germany;

-- 21. NULL handling: ISNULL (port and customs_duty_pct contain blanks)
SELECT trade_id,
       ISNULL(port, 'Unknown')       AS port_clean,
       ISNULL(customs_duty_pct, 0)   AS customs_duty_pct_clean
FROM Trade_Germany;

-- 22. Trade balance at country level
SELECT country_code,
       SUM(CASE WHEN flow = 'Export' THEN trade_value_usd ELSE 0 END) AS india_exports_usd,
       SUM(CASE WHEN flow = 'Import' THEN trade_value_usd ELSE 0 END) AS india_imports_usd,
       SUM(CASE WHEN flow = 'Export' THEN trade_value_usd
                WHEN flow = 'Import' THEN -trade_value_usd ELSE 0 END) AS india_trade_balance_usd
FROM Trade_Germany
GROUP BY country_code;

-- 23. Port performance: count, value and average duty
SELECT ISNULL(port, 'Unknown') AS port,
       COUNT(*)                AS transactions,
       SUM(trade_value_usd)    AS total_value_usd,
       AVG(customs_duty_pct)   AS avg_duty_pct
FROM Trade_Germany
GROUP BY ISNULL(port, 'Unknown')
ORDER BY total_value_usd DESC;

-- 24. Transport mode share of total value
SELECT transport_mode,
       SUM(trade_value_usd) AS total_value_usd,
       CAST(100.0 * SUM(trade_value_usd) / SUM(SUM(trade_value_usd)) OVER () AS DECIMAL(5,2)) AS pct_of_total
FROM Trade_Germany
GROUP BY transport_mode
ORDER BY total_value_usd DESC;

-- 25. Yearly totals and year-over-year growth
WITH Yearly AS (
    SELECT YEAR(trade_date) AS trade_year, SUM(trade_value_usd) AS yearly_value
    FROM Trade_Germany
    GROUP BY YEAR(trade_date)
)
SELECT trade_year, yearly_value,
       LAG(yearly_value) OVER (ORDER BY trade_year) AS previous_year_value,
       CAST(100.0 * (yearly_value - LAG(yearly_value) OVER (ORDER BY trade_year))
            / NULLIF(LAG(yearly_value) OVER (ORDER BY trade_year), 0) AS DECIMAL(8,2)) AS yoy_growth_pct
FROM Yearly
ORDER BY trade_year;
