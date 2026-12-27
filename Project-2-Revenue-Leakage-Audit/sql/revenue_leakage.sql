-- PROJECT 2: THE REVENUE LEAKAGE AUDIT   (PostgreSQL)
-- First create a database called revenue_leakage in pgAdmin, then open its Query Tool.

-- STEP 1: build six empty tables
CREATE TABLE clients (client_id text PRIMARY KEY, client_name text, region text);
CREATE TABLE contracts (
    contract_id text PRIMARY KEY, client_id text REFERENCES clients, contract_type text,
    start_date date, end_date date, monthly_fee numeric, uplift_pct numeric, uplift_from date,
    discount_pct numeric, discount_until date, backbill_days int);
CREATE TABLE rate_cards (
    contract_id text REFERENCES contracts, role text, hourly_rate numeric, valid_from date, valid_to date);
CREATE TABLE timesheets (
    timesheet_id text PRIMARY KEY, contract_id text REFERENCES contracts, employee_id text, role text,
    week_ending date, hours numeric, billable text, approval_status text);
CREATE TABLE invoices (
    invoice_no text PRIMARY KEY, contract_id text REFERENCES contracts, invoice_date date,
    period_month date, status text);
CREATE TABLE invoice_lines (
    line_id text PRIMARY KEY, invoice_no text REFERENCES invoices, role text,
    quantity numeric, rate numeric, amount numeric);

-- STEP 2: after importing the CSV files, count the rows
SELECT 'clients' AS table_name, count(*) FROM clients
UNION ALL SELECT 'contracts', count(*) FROM contracts
UNION ALL SELECT 'rate_cards', count(*) FROM rate_cards
UNION ALL SELECT 'timesheets', count(*) FROM timesheets
UNION ALL SELECT 'invoices', count(*) FROM invoices
UNION ALL SELECT 'invoice_lines', count(*) FROM invoice_lines;

-- STEP 3: safety check. No two prices may cover the same day (must return 0 rows)
SELECT a.contract_id, a.role
FROM rate_cards a
JOIN rate_cards b ON a.contract_id = b.contract_id AND a.role = b.role
                 AND a.valid_from < b.valid_from AND a.valid_to >= b.valid_from;

-- STEP 4: what SHOULD we have billed for people's time?
CREATE OR REPLACE VIEW v_should_time AS
SELECT t.contract_id,
       date_trunc('month', t.week_ending)::date AS period_month,
       t.role,
       sum(t.hours)                 AS right_hours,
       max(r.hourly_rate)           AS right_rate,
       sum(t.hours * r.hourly_rate) AS right_amount
FROM timesheets t
JOIN rate_cards r ON r.contract_id = t.contract_id AND r.role = t.role
                 AND t.week_ending BETWEEN r.valid_from AND r.valid_to
WHERE t.billable = 'Y' AND t.approval_status = 'Approved'
GROUP BY 1, 2, 3;

-- STEP 5: what SHOULD we have billed for subscriptions? One row per contract per month
CREATE OR REPLACE VIEW v_should_subscription AS
SELECT c.contract_id, m::date AS period_month,
       c.monthly_fee,
       CASE WHEN m >= c.uplift_from    THEN c.uplift_pct   ELSE 0 END AS uplift_due,
       CASE WHEN m <= c.discount_until THEN c.discount_pct ELSE 0 END AS discount_due,
       round(c.monthly_fee
             * (1 + CASE WHEN m >= c.uplift_from    THEN c.uplift_pct   ELSE 0 END / 100)
             * (1 - CASE WHEN m <= c.discount_until THEN c.discount_pct ELSE 0 END / 100), 2) AS right_amount
FROM contracts c
CROSS JOIN LATERAL generate_series(c.start_date, c.end_date, interval '1 month') AS m
WHERE c.contract_type = 'SUBSCRIPTION';

-- STEP 6: find invoices that are twins (same contract, month and total)
CREATE OR REPLACE VIEW v_invoice_twins AS
WITH totals AS (
    SELECT i.invoice_no, i.contract_id, i.period_month, sum(l.amount) AS invoice_total
    FROM invoices i JOIN invoice_lines l USING (invoice_no)
    WHERE i.status = 'Issued'
    GROUP BY 1, 2, 3
)
SELECT *, row_number() OVER (PARTITION BY contract_id, period_month, invoice_total
                             ORDER BY invoice_no) AS copy_no
FROM totals;

-- STEP 7: what DID we bill? (first copies only, cancelled invoices left out)
CREATE OR REPLACE VIEW v_billed AS
SELECT t.contract_id, t.period_month, l.role,
       sum(l.quantity) AS billed_qty,
       sum(l.amount) / sum(l.quantity) AS billed_rate,
       sum(l.amount)   AS billed_amount
FROM v_invoice_twins t JOIN invoice_lines l USING (invoice_no)
WHERE t.copy_no = 1
GROUP BY 1, 2, 3;

-- STEP 8: compare SHOULD with DID, and give every gap a reason
CREATE OR REPLACE VIEW v_leaks AS
WITH time_gap AS (
    SELECT COALESCE(s.contract_id, b.contract_id)   AS contract_id,
           COALESCE(s.period_month, b.period_month) AS period_month,
           COALESCE(s.role, b.role)                 AS role,
           s.right_hours, s.right_rate, b.billed_qty, b.billed_rate,
           (COALESCE(s.right_hours, 0) - COALESCE(b.billed_qty, 0)) * COALESCE(s.right_rate, b.billed_rate) AS hours_gap,
           COALESCE(b.billed_qty, 0) * (COALESCE(s.right_rate, b.billed_rate) - COALESCE(b.billed_rate, 0)) AS rate_gap
    FROM v_should_time s
    FULL JOIN (SELECT * FROM v_billed WHERE role <> 'Subscription') b
           ON b.contract_id = s.contract_id AND b.period_month = s.period_month AND b.role = s.role
),
sub_gap AS (
    SELECT s.contract_id, s.period_month, b.billed_amount, s.uplift_due, s.discount_due,
           c.discount_pct, c.discount_until, s.right_amount - COALESCE(b.billed_amount, 0) AS gap
    FROM v_should_subscription s
    JOIN contracts c USING (contract_id)
    LEFT JOIN v_billed b ON b.contract_id = s.contract_id AND b.period_month = s.period_month
)
SELECT contract_id, period_month, role,
       CASE WHEN billed_qty IS NULL THEN 'Work never billed'
            WHEN hours_gap > 0      THEN 'Hours missed'
            ELSE 'Hours billed without approval' END AS issue,
       round(hours_gap, 2) AS amount_inr
FROM time_gap WHERE abs(hours_gap) > 1
UNION ALL
SELECT contract_id, period_month, role, 'Old rate used', round(rate_gap, 2)
FROM time_gap WHERE billed_qty IS NOT NULL AND abs(rate_gap) > 1
UNION ALL
SELECT contract_id, period_month, 'Subscription',
       CASE WHEN billed_amount IS NULL THEN 'Work never billed'
            WHEN discount_pct > 0 AND discount_due = 0 AND period_month > discount_until
                 AND abs(gap - (billed_amount + gap) * discount_pct / 100) < 1 THEN 'Expired discount given'
            WHEN uplift_due > 0 THEN 'Price rise missed'
            ELSE 'Look at this by hand' END,
       round(gap, 2)
FROM sub_gap WHERE abs(gap) > 1
UNION ALL
SELECT contract_id, period_month, 'All lines', 'Billed twice', -invoice_total
FROM v_invoice_twins WHERE copy_no > 1;

-- STEP 9: the answer. Never add the two directions together
SELECT CASE WHEN amount_inr > 0 THEN 'We billed too LITTLE' ELSE 'We billed too MUCH' END AS direction,
       issue, count(*) AS cases, round(sum(amount_inr)) AS amount_inr
FROM v_leaks
GROUP BY 1, 2 ORDER BY 1, 4 DESC;

-- STEP 10: can we still ask for the money? The contract sets a time limit
CREATE OR REPLACE VIEW v_leak_register AS
SELECT row_number() OVER (ORDER BY abs(l.amount_inr) DESC, l.contract_id, l.period_month, l.role, l.issue) AS case_no,
       l.contract_id, c2.client_name, c2.region, c.contract_type, l.period_month, l.role, l.issue, l.amount_inr,
       ((l.period_month + interval '1 month' - interval '1 day')::date + c.backbill_days) AS last_day_to_bill,
       CASE WHEN l.amount_inr < 0 THEN 'Give credit note'
            WHEN (l.period_month + interval '1 month' - interval '1 day')::date + c.backbill_days < date '2026-04-10'
                 THEN 'Too late - lost'
            WHEN (l.period_month + interval '1 month' - interval '1 day')::date + c.backbill_days < date '2026-05-10'
                 THEN 'Bill now - under 30 days left'
            ELSE 'Can still bill' END AS action
FROM v_leaks l
JOIN contracts c USING (contract_id)
JOIN clients c2 ON c2.client_id = c.client_id;

SELECT action, count(*) AS cases, round(sum(amount_inr)) AS amount_inr
FROM v_leak_register GROUP BY action ORDER BY amount_inr DESC;

-- STEP 11: money still waiting for a manager's approval (a warning, not a leak)
SELECT count(*) AS weeks_waiting, sum(t.hours) AS hours, round(sum(t.hours * r.hourly_rate)) AS amount_inr
FROM timesheets t
JOIN rate_cards r ON r.contract_id = t.contract_id AND r.role = t.role
                 AND t.week_ending BETWEEN r.valid_from AND r.valid_to
WHERE t.billable = 'Y' AND t.approval_status = 'Pending';

