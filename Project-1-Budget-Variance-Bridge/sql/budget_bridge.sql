-- PROJECT 1: WHY DID WE MISS THE BUDGET?   (Microsoft SQL Server)
-- Run one step at a time: select the step, then press F5.

-- STEP 1: make a home for the project
CREATE DATABASE BudgetBridge;
GO
USE BudgetBridge;
GO
-- Now import the 5 CSV files with the Import Flat File wizard.
-- Table names: stg_products, stg_regions, stg_fx, stg_budget, stg_sales
-- In "Modify Columns", set every column to nvarchar(100).
GO

-- STEP 2: count what arrived
SELECT 'stg_products' AS table_name, COUNT(*) AS row_count FROM stg_products
UNION ALL SELECT 'stg_regions', COUNT(*) FROM stg_regions
UNION ALL SELECT 'stg_fx',      COUNT(*) FROM stg_fx
UNION ALL SELECT 'stg_budget',  COUNT(*) FROM stg_budget
UNION ALL SELECT 'stg_sales',   COUNT(*) FROM stg_sales;
GO

-- STEP 3: look for mess before you clean it
SELECT region_text, COUNT(*) AS row_count FROM stg_sales GROUP BY region_text ORDER BY region_text;
SELECT status, COUNT(*) AS row_count FROM stg_sales GROUP BY status;
SELECT COUNT(*) AS extra_copies
FROM (SELECT ROW_NUMBER() OVER (PARTITION BY line_id ORDER BY line_id) AS copy_no FROM stg_sales) t
WHERE copy_no > 1;
GO

-- STEP 4: a small dictionary that translates region spellings
CREATE TABLE region_alias (region_text nvarchar(100) PRIMARY KEY, region_id nvarchar(10) NOT NULL);
INSERT INTO region_alias VALUES
('India','R1'),('IN','R1'),
('Europe','R2'),('EU','R2'),
('Middle East','R3'),('Middle-East','R3'),('ME','R3'),
('North America','R4'),('N. America','R4'),('NA','R4');
GO

-- STEP 5: the clean sales view
CREATE OR ALTER VIEW vw_sales_clean AS
WITH numbered AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY line_id ORDER BY line_id) AS copy_no
    FROM stg_sales
),
typed AS (
    SELECT line_id,
           CASE WHEN sale_date LIKE '%/%' THEN TRY_CONVERT(date, sale_date, 103)
                ELSE TRY_CONVERT(date, sale_date, 23) END AS sale_date,
           LTRIM(RTRIM(region_text)) AS region_text,
           product_id,
           TRY_CONVERT(int, units) AS units,
           TRY_CONVERT(decimal(18,2), REPLACE(unit_price_local, ',', '')) AS price_local
    FROM numbered
    WHERE copy_no = 1 AND status = 'Posted'
)
SELECT t.line_id, t.sale_date,
       DATEFROMPARTS(YEAR(t.sale_date), MONTH(t.sale_date), 1) AS month_start,
       a.region_id, r.currency, t.product_id, t.units, t.price_local
FROM typed t
LEFT JOIN region_alias a ON a.region_text = t.region_text
LEFT JOIN stg_regions r  ON r.region_id = a.region_id;
GO

-- STEP 6: prove the cleaning worked (every "problem" number must be 0)
SELECT COUNT(*) AS clean_rows,
       SUM(CASE WHEN sale_date   IS NULL THEN 1 ELSE 0 END) AS bad_dates,
       SUM(CASE WHEN region_id   IS NULL THEN 1 ELSE 0 END) AS bad_regions,
       SUM(CASE WHEN price_local IS NULL THEN 1 ELSE 0 END) AS bad_prices
FROM vw_sales_clean;
GO

-- STEP 7: put budget and actual side by side, one row per month + region + product
CREATE OR ALTER VIEW vw_side_by_side AS
WITH fx AS (
    SELECT CONVERT(date, month_start, 23) AS month_start, currency,
           CONVERT(decimal(18,6), inr_per_unit) AS fx_rate
    FROM stg_fx
),
actual AS (
    SELECT s.month_start, s.region_id, s.product_id,
           SUM(s.units) AS a_units,
           SUM(s.units * s.price_local) / SUM(s.units) AS a_price,
           MAX(f.fx_rate) AS a_fx
    FROM vw_sales_clean s
    JOIN fx f ON f.month_start = s.month_start AND f.currency = s.currency
    WHERE s.month_start >= '2025-04-01'
    GROUP BY s.month_start, s.region_id, s.product_id
),
budget AS (
    SELECT CONVERT(date, month_start, 23) AS month_start, region_id, product_id,
           CONVERT(int, budget_units) AS b_units,
           CONVERT(decimal(18,2), budget_price_local) AS b_price,
           CONVERT(decimal(18,6), budget_fx) AS b_fx
    FROM stg_budget
)
SELECT b.month_start, b.region_id, b.product_id,
       CAST(b.b_units AS float) AS b_units, CAST(b.b_price AS float) AS b_price, CAST(b.b_fx AS float) AS b_fx,
       CAST(COALESCE(a.a_units, 0) AS float)       AS a_units,
       CAST(COALESCE(a.a_price, b.b_price) AS float) AS a_price,
       CAST(COALESCE(a.a_fx, b.b_fx) AS float)     AS a_fx
FROM budget b
LEFT JOIN actual a
  ON a.month_start = b.month_start AND a.region_id = b.region_id AND a.product_id = b.product_id;
GO

-- STEP 8: the bridge. Split every gap into four reasons
CREATE OR ALTER VIEW vw_bridge AS
WITH avg_price AS (
    SELECT SUM(b_units * b_price * b_fx) / SUM(b_units) AS avg_b_price FROM vw_side_by_side
)
SELECT s.month_start, s.region_id, s.product_id,
       s.b_units * s.b_price * s.b_fx                       AS budget_inr,
       s.a_units * s.a_price * s.a_fx                       AS actual_inr,
       (s.a_units - s.b_units) * p.avg_b_price              AS volume_effect,
       (s.a_units - s.b_units) * (s.b_price * s.b_fx - p.avg_b_price) AS mix_effect,
       s.a_units * (s.a_price - s.b_price) * s.b_fx         AS price_effect,
       s.a_units * s.a_price * (s.a_fx - s.b_fx)            AS currency_effect
FROM vw_side_by_side s CROSS JOIN avg_price p;
GO

-- STEP 9: the headline, in lakhs. "unexplained" must be 0
SELECT CAST(SUM(budget_inr)/100000 AS decimal(12,1)) AS budget,
       CAST(SUM(volume_effect)/100000 AS decimal(12,1)) AS volume,
       CAST(SUM(mix_effect)/100000 AS decimal(12,1)) AS mix,
       CAST(SUM(price_effect)/100000 AS decimal(12,1)) AS price,
       CAST(SUM(currency_effect)/100000 AS decimal(12,1)) AS currency,
       CAST(SUM(actual_inr)/100000 AS decimal(12,1)) AS actual,
       CAST(ROUND(SUM(actual_inr - budget_inr - volume_effect - mix_effect - price_effect - currency_effect), 2) AS decimal(12,2)) AS unexplained
FROM vw_bridge;
GO

-- STEP 10: who caused it? Same split by region
SELECT r.region_name,
       CAST(SUM(b.budget_inr)/100000 AS decimal(12,1)) AS budget,
       CAST(SUM(b.volume_effect + b.mix_effect)/100000 AS decimal(12,1)) AS volume_and_mix,
       CAST(SUM(b.price_effect)/100000 AS decimal(12,1)) AS price,
       CAST(SUM(b.currency_effect)/100000 AS decimal(12,1)) AS currency,
       CAST(SUM(b.actual_inr - b.budget_inr)/100000 AS decimal(12,1)) AS total_gap
FROM vw_bridge b JOIN stg_regions r ON r.region_id = b.region_id
GROUP BY r.region_name
ORDER BY total_gap;
GO

-- STEP 11: the five biggest price problems (region + product + half-year)
SELECT TOP 5 r.region_name, p.product_name,
       CASE WHEN b.month_start < '2025-10-01' THEN 'Apr-Sep 2025' ELSE 'Oct 2025-Mar 2026' END AS half_year,
       CAST(SUM(b.price_effect)/100000 AS decimal(12,1)) AS price_effect
FROM vw_bridge b
JOIN stg_regions r  ON r.region_id  = b.region_id
JOIN stg_products p ON p.product_id = b.product_id
GROUP BY r.region_name, p.product_name,
         CASE WHEN b.month_start < '2025-10-01' THEN 'Apr-Sep 2025' ELSE 'Oct 2025-Mar 2026' END
ORDER BY SUM(b.price_effect);
GO

-- STEP 12: 24 months of revenue for the Excel forecast test
SELECT s.month_start,
       CAST(SUM(s.units * s.price_local * f.fx)/100000 AS decimal(12,2)) AS revenue_lakhs
FROM vw_sales_clean s
JOIN (SELECT CONVERT(date, month_start, 23) AS month_start, currency,
             CONVERT(decimal(18,6), inr_per_unit) AS fx FROM stg_fx) f
  ON f.month_start = s.month_start AND f.currency = s.currency
GROUP BY s.month_start
ORDER BY s.month_start;
GO

-- STEP 13: a tall, thin copy of the bridge for the Power BI waterfall chart
CREATE OR ALTER VIEW vw_drivers AS
SELECT b.month_start, b.region_id, b.product_id, d.sort_no, d.driver, d.amount_inr
FROM vw_bridge b
CROSS APPLY (VALUES (1, 'Volume',   b.volume_effect),
                    (2, 'Mix',      b.mix_effect),
                    (3, 'Price',    b.price_effect),
                    (4, 'Currency', b.currency_effect)) AS d(sort_no, driver, amount_inr);
GO
SELECT driver, CAST(SUM(amount_inr)/100000 AS decimal(12,1)) AS lakhs FROM vw_drivers GROUP BY driver, sort_no ORDER BY sort_no;
GO
