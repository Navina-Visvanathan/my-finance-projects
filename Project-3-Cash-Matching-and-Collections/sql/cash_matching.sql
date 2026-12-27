-- PROJECT 3: THE CASH MATCHING AND COLLECTIONS ENGINE   (PostgreSQL)
-- First create a database called cash_matching in pgAdmin, then open its Query Tool.

-- STEP 1: build five empty tables
CREATE TABLE customers (customer_id text PRIMARY KEY, customer_name text, terms_days int, deducts_tds text, credit_limit numeric);
CREATE TABLE payer_names (name_on_bank text PRIMARY KEY, customer_id text REFERENCES customers);
CREATE TABLE invoices (invoice_no text PRIMARY KEY, customer_id text REFERENCES customers, invoice_date date, due_date date,
                       net_amount numeric, gst_amount numeric, total_amount numeric);
CREATE TABLE bank_receipts (receipt_id text PRIMARY KEY, bank_ref text, value_date date, amount numeric, narration text);
CREATE TABLE disputes (invoice_no text PRIMARY KEY REFERENCES invoices, dispute_reason text, opened_on date);

-- STEP 2: after importing the CSV files, count the rows
SELECT 'customers' AS table_name, count(*) FROM customers
UNION ALL SELECT 'payer_names', count(*) FROM payer_names
UNION ALL SELECT 'invoices', count(*) FROM invoices
UNION ALL SELECT 'bank_receipts', count(*) FROM bank_receipts
UNION ALL SELECT 'disputes', count(*) FROM disputes;

-- STEP 3: clean the receipts. Drop repeated bank lines and work out who paid
CREATE TABLE receipts_clean AS
SELECT r.receipt_id, r.bank_ref, r.value_date, r.amount, r.narration,
       (SELECT p.customer_id FROM payer_names p
        WHERE r.narration LIKE '%-' || p.name_on_bank || '-%') AS customer_id
FROM (SELECT *, row_number() OVER (PARTITION BY bank_ref ORDER BY receipt_id) AS copy_no
      FROM bank_receipts) r
WHERE copy_no = 1;

SELECT count(*) AS real_receipts, count(*) FILTER (WHERE customer_id IS NULL) AS payer_unknown
FROM receipts_clean;

-- STEP 4: pull invoice numbers out of the messy text
CREATE TABLE receipt_refs AS
SELECT DISTINCT r.receipt_id, 'INV-25-' || m[1] AS invoice_no
FROM receipts_clean r
CROSS JOIN LATERAL regexp_matches(upper(r.narration), 'INV[-/ ]?25[-/ ]?(\d{4})', 'g') AS m;

-- STEP 5: what could each invoice be paid as? In full, or in full minus 10% TDS
CREATE VIEW v_expected AS
SELECT i.*, c.deducts_tds,
       CASE WHEN c.deducts_tds = 'Y' THEN round(i.net_amount * 0.10, 2) ELSE 0 END AS tds,
       i.total_amount - CASE WHEN c.deducts_tds = 'Y' THEN round(i.net_amount * 0.10, 2) ELSE 0 END AS expected_cash
FROM invoices i JOIN customers c USING (customer_id);

-- STEP 6: the results table that every rule writes into
CREATE TABLE matches (
    receipt_id text, invoice_no text PRIMARY KEY, rule_no int, rule_name text, cash_applied numeric, tds numeric);

-- STEP 7: Rule 1. Invoice number is quoted, the customer agrees, and the money agrees
--         (works for one invoice or several on the same payment)
INSERT INTO matches
WITH grouped AS (
    SELECT f.receipt_id, sum(e.expected_cash) AS expected_total,
           bool_and(e.customer_id = r.customer_id) AS same_customer, r.amount
    FROM receipt_refs f JOIN receipts_clean r USING (receipt_id) JOIN v_expected e USING (invoice_no)
    GROUP BY f.receipt_id, r.amount
)
SELECT f.receipt_id, f.invoice_no, 1, 'Invoice number + customer + amount', e.expected_cash, e.tds
FROM grouped g JOIN receipt_refs f USING (receipt_id) JOIN v_expected e USING (invoice_no)
WHERE g.same_customer AND abs(g.expected_total - g.amount) <= 1;

-- STEP 8: Rule 2. Number and customer agree, but the payment is a bit short (up to 60% short)
INSERT INTO matches
SELECT r.receipt_id, e.invoice_no, 2, 'Short payment', r.amount, e.tds
FROM receipts_clean r
JOIN receipt_refs f USING (receipt_id)
JOIN v_expected e USING (invoice_no)
WHERE e.customer_id = r.customer_id
  AND r.amount < e.expected_cash - 1 AND r.amount >= e.expected_cash * 0.40
  AND (SELECT count(*) FROM receipt_refs x WHERE x.receipt_id = r.receipt_id) = 1
ON CONFLICT (invoice_no) DO NOTHING;

-- STEP 9: Rule 3. No usable number. Same customer, same money, and only ONE possible invoice
INSERT INTO matches
WITH options AS (
    SELECT r.receipt_id, e.invoice_no, e.expected_cash, e.tds,
           count(*) OVER (PARTITION BY r.receipt_id) AS invoices_that_fit,
           count(*) OVER (PARTITION BY e.invoice_no) AS receipts_that_fit
    FROM receipts_clean r
    JOIN v_expected e ON e.customer_id = r.customer_id AND abs(e.expected_cash - r.amount) <= 1
                     AND e.invoice_date <= r.value_date
    WHERE NOT EXISTS (SELECT 1 FROM matches m WHERE m.receipt_id = r.receipt_id)
      AND NOT EXISTS (SELECT 1 FROM matches m WHERE m.invoice_no = e.invoice_no)
)
SELECT receipt_id, invoice_no, 3, 'Customer + amount, only one fit', expected_cash, tds
FROM options WHERE invoices_that_fit = 1 AND receipts_that_fit = 1;

-- STEP 10: Rule 4. One payment for TWO invoices, no number, and only one pair adds up
INSERT INTO matches
WITH free_inv AS (
    SELECT * FROM v_expected e WHERE NOT EXISTS (SELECT 1 FROM matches m WHERE m.invoice_no = e.invoice_no)
),
pairs AS (
    SELECT r.receipt_id, a.invoice_no AS inv_a, b.invoice_no AS inv_b,
           a.expected_cash AS cash_a, b.expected_cash AS cash_b, a.tds AS tds_a, b.tds AS tds_b,
           count(*) OVER (PARTITION BY r.receipt_id) AS pairs_that_fit
    FROM receipts_clean r
    JOIN free_inv a ON a.customer_id = r.customer_id AND a.invoice_date <= r.value_date
    JOIN free_inv b ON b.customer_id = r.customer_id AND b.invoice_date <= r.value_date
                   AND b.invoice_no > a.invoice_no
    WHERE abs(a.expected_cash + b.expected_cash - r.amount) <= 1
      AND NOT EXISTS (SELECT 1 FROM matches m WHERE m.receipt_id = r.receipt_id)
)
SELECT receipt_id, inv_a, 4, 'Two invoices add up', cash_a, tds_a FROM pairs WHERE pairs_that_fit = 1
UNION ALL
SELECT receipt_id, inv_b, 4, 'Two invoices add up', cash_b, tds_b FROM pairs WHERE pairs_that_fit = 1
ON CONFLICT (invoice_no) DO NOTHING;

-- STEP 11: send doubtful matches to a person. 'Less deduction' means the customer paid less than the bill,
-- so a full-amount match found by Rule 3 can't be trusted
SELECT CASE WHEN r.narration ILIKE '%INV%25%' THEN 'Typed a bill number'
            ELSE split_part(r.narration, '-', 3) END AS bank_words,
       count(*) AS payments
FROM matches m JOIN receipts_clean r USING (receipt_id)
WHERE m.rule_no = 3
GROUP BY 1 ORDER BY 2 DESC;

DELETE FROM matches m
USING receipts_clean r
WHERE r.receipt_id = m.receipt_id
  AND m.rule_no = 3
  AND r.narration LIKE '%LESS DEDUCTION%';

-- STEP 12: the scoreboard. How much did each rule solve?
SELECT rule_no, rule_name, count(DISTINCT receipt_id) AS receipts, count(*) AS invoices, round(sum(cash_applied)) AS cash
FROM matches GROUP BY 1, 2
UNION ALL
SELECT 9, 'Left for a human', count(*), 0, round(sum(amount))
FROM receipts_clean r WHERE NOT EXISTS (SELECT 1 FROM matches m WHERE m.receipt_id = r.receipt_id)
ORDER BY 1;

-- STEP 13: the human's to-do list, with a hint for each line
CREATE VIEW v_human_queue AS
SELECT r.receipt_id, r.value_date, r.amount, c.customer_name, r.narration,
       CASE WHEN r.customer_id IS NULL THEN 'Unknown payer: ask the bank'
            WHEN EXISTS (SELECT 1 FROM receipt_refs f JOIN invoices i USING (invoice_no)
                         WHERE f.receipt_id = r.receipt_id AND i.customer_id <> r.customer_id)
                 THEN 'Quoted number belongs to another customer'
            WHEN EXISTS (SELECT 1 FROM v_expected e WHERE e.customer_id = r.customer_id
                         AND abs(e.expected_cash - r.amount) <= 1)
                 THEN 'More than one invoice fits: ask the customer'
            ELSE 'No clear fit: ask the customer' END AS hint
FROM receipts_clean r LEFT JOIN customers c USING (customer_id)
WHERE NOT EXISTS (SELECT 1 FROM matches m WHERE m.receipt_id = r.receipt_id);

SELECT hint, count(*) AS receipts, sum(amount) AS cash FROM v_human_queue GROUP BY hint ORDER BY 2 DESC;


-- STEP 14: what is still owed on 31 March 2026, and how old is it?
CREATE VIEW v_open_invoices AS
SELECT e.invoice_no, e.customer_id, c.customer_name, e.invoice_date, e.due_date, e.total_amount,
       e.total_amount - COALESCE(m.cash_applied + m.tds, 0) AS still_owed,
       date '2026-03-31' - e.due_date AS days_late,
       CASE WHEN date '2026-03-31' <= e.due_date THEN '0 Not due yet'
            WHEN date '2026-03-31' - e.due_date <= 30 THEN '1 1-30 days late'
            WHEN date '2026-03-31' - e.due_date <= 60 THEN '2 31-60 days late'
            WHEN date '2026-03-31' - e.due_date <= 90 THEN '3 61-90 days late'
            ELSE '4 Over 90 days late' END AS age_bucket,
       d.dispute_reason
FROM v_expected e
JOIN customers c USING (customer_id)
LEFT JOIN matches m USING (invoice_no)
LEFT JOIN disputes d USING (invoice_no)
WHERE e.total_amount - COALESCE(m.cash_applied + m.tds, 0) > 1;

SELECT age_bucket, count(*) AS invoices, round(sum(still_owed)) AS still_owed
FROM v_open_invoices GROUP BY 1 ORDER BY 1;

-- STEP 15: expected credit loss. Older money is less likely to arrive (rates are practice numbers)
CREATE TABLE loss_rates (age_bucket text PRIMARY KEY, loss_rate numeric);
INSERT INTO loss_rates VALUES ('0 Not due yet', 0.005), ('1 1-30 days late', 0.02), ('2 31-60 days late', 0.05),
                              ('3 61-90 days late', 0.12), ('4 Over 90 days late', 0.35);
SELECT round(sum(o.still_owed * l.loss_rate)) AS expected_loss
FROM v_open_invoices o JOIN loss_rates l USING (age_bucket);

-- STEP 16: DSO = how many days of sales are stuck with customers (last 90 days of sales)
SELECT round((SELECT sum(still_owed) FROM v_open_invoices)
             / (SELECT sum(total_amount) FROM invoices WHERE invoice_date > date '2026-03-31' - 90) * 90, 1) AS dso_days;

-- STEP 17: who should we call first?
CREATE VIEW v_call_list AS
WITH held AS (
    SELECT customer_id, sum(amount) AS cash_waiting
    FROM receipts_clean r
    WHERE customer_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM matches m WHERE m.receipt_id = r.receipt_id)
    GROUP BY 1
)
SELECT o.customer_id, o.customer_name,
       round(sum(o.still_owed)) AS total_owed,
       round(sum(o.still_owed) FILTER (WHERE o.days_late > 0 AND o.dispute_reason IS NULL)) AS late_and_not_disputed,
       round(COALESCE(sum(o.still_owed) FILTER (WHERE o.dispute_reason IS NOT NULL), 0)) AS disputed,
       max(o.days_late) AS oldest_days_late,
       round(COALESCE(max(h.cash_waiting), 0)) AS cash_we_hold_unmatched,
       round(sum(o.still_owed * l.loss_rate) FILTER (WHERE o.dispute_reason IS NULL)) AS priority_score,
       CASE WHEN COALESCE(max(h.cash_waiting), 0) >= 0.5 * sum(o.still_owed) FILTER (WHERE o.days_late > 0 AND o.dispute_reason IS NULL)
            THEN 'STOP: match their money first' ELSE 'Call' END AS what_to_do
FROM v_open_invoices o
JOIN loss_rates l USING (age_bucket)
LEFT JOIN held h USING (customer_id)
GROUP BY 1, 2
HAVING sum(o.still_owed) FILTER (WHERE o.days_late > 0 AND o.dispute_reason IS NULL) > 0
ORDER BY priority_score DESC;

SELECT customer_name, late_and_not_disputed, disputed, oldest_days_late, cash_we_hold_unmatched, priority_score, what_to_do
FROM v_call_list LIMIT 10;
