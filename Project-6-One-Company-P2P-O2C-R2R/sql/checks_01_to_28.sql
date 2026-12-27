-- ONE COMPANY, THREE CYCLES: Tamarind Home, April to September 2026   (PostgreSQL)
-- Simulated data. The company, suppliers, customers, staff and amounts are invented.
-- Before you start: create a database called tamarind and run ../data/00_load_all_tables.sql once.
-- Then run this file one query at a time, from top to bottom. Amounts are in rupees.
-- Checks 29 to 32 are done in the workbook, not in SQL.

-- CHECK 1. Goods accepted compared with goods ordered. Result: 36 orders differ
SELECT p.po_no,
       p.po_date,
       p.qty_ordered,
       COALESCE(g.accepted, 0) AS accepted
FROM purchase_orders p
LEFT JOIN (
    SELECT po_no,
           SUM(qty_received - qty_rejected) AS accepted
    FROM goods_received
    GROUP BY po_no
) g ON p.po_no = g.po_no
WHERE COALESCE(g.accepted, 0) <> p.qty_ordered
ORDER BY p.po_no;

-- CHECK 2. Same supplier bill entered twice, after cleaning the number. Result: 9 bills
SELECT supplier_id,
       UPPER(REGEXP_REPLACE(supplier_bill_no, '[^A-Za-z0-9]', '', 'g')) AS clean_no,
       COUNT(*) AS times
FROM supplier_bills
GROUP BY supplier_id, clean_no
HAVING COUNT(*) > 1;

-- CHECK 2, total. The later copy of each bill. Result: 2,07,288.48
SELECT SUM(amount)
FROM (
    SELECT amount,
           ROW_NUMBER() OVER (
               PARTITION BY supplier_id,
                            UPPER(REGEXP_REPLACE(supplier_bill_no, '[^A-Za-z0-9]', '', 'g'))
               ORDER BY entered_on
           ) AS copy_no
    FROM supplier_bills
) x
WHERE copy_no > 1;

-- PREPARATION. A clean list of bills: repeats removed, order numbers tidied. Later checks use it. Result: 1,077 bills
CREATE VIEW clean_bills AS
SELECT *
FROM (
    SELECT *,
           'PO-' || RIGHT(TRIM(po_no_typed), 5) AS clean_po,
           ROW_NUMBER() OVER (
               PARTITION BY supplier_id,
                            UPPER(REGEXP_REPLACE(supplier_bill_no, '[^A-Za-z0-9]', '', 'g'))
               ORDER BY entered_on
           ) AS copy_no
    FROM supplier_bills
) x
WHERE copy_no = 1;

-- CHECK 3. Billed for more than we accepted. Result: 18 orders; 1,28,803.97
SELECT b.clean_po,
       g.accepted,
       b.billed,
       b.billed - g.accepted AS extra_qty,
       (b.billed - g.accepted) * b.price AS extra_amount
FROM (
    SELECT clean_po,
           SUM(qty) AS billed,
           MAX(price) AS price
    FROM clean_bills
    GROUP BY clean_po
) b
JOIN (
    SELECT po_no,
           SUM(qty_received - qty_rejected) AS accepted
    FROM goods_received
    GROUP BY po_no
) g ON b.clean_po = g.po_no
WHERE b.billed > g.accepted
ORDER BY extra_amount DESC;

-- CHECK 4, part A. Goods bill, but nothing arrived. Result: 5 bills; 2,69,710
SELECT bill_id, clean_po, qty, price, amount
FROM clean_bills
WHERE item_id IS NOT NULL
  AND po_no_typed IS NOT NULL
  AND clean_po NOT IN (SELECT po_no FROM goods_received)
ORDER BY amount DESC;

-- CHECK 4, part B. Goods bill with no purchase order. Result: 8 bills; 2,16,660
SELECT b.bill_id, b.supplier_id, s.supplier_name, b.qty, b.amount
FROM clean_bills b
JOIN suppliers s ON b.supplier_id = s.supplier_id
WHERE b.item_id IS NOT NULL
  AND b.po_no_typed IS NULL
ORDER BY b.supplier_id, b.amount DESC;

-- CHECK 5. Price more than 1% above the order. Result: 14 bills; 31,255.35
SELECT b.bill_id,
       b.clean_po,
       b.qty,
       p.po_price,
       b.price AS billed_price,
       ROUND((b.price - p.po_price) / p.po_price * 100, 1) AS percent_extra,
       (b.price - p.po_price) * b.qty AS extra_amount
FROM clean_bills b
JOIN purchase_orders p ON b.clean_po = p.po_no
WHERE b.price > p.po_price * 1.01
ORDER BY extra_amount DESC;

-- CHECK 6. Small price increases that keep happening. Result: one supplier, 65 bills; 22,101.03
SELECT b.supplier_id,
       s.supplier_name,
       COUNT(*) AS bills_with_small_extra,
       ROUND(AVG((b.price - p.po_price) / p.po_price * 100), 2) AS avg_percent,
       ROUND(SUM((b.price - p.po_price) * b.qty), 2) AS extra_amount
FROM clean_bills b
JOIN purchase_orders p ON b.clean_po = p.po_no
JOIN suppliers s ON b.supplier_id = s.supplier_id
WHERE b.price > p.po_price
  AND b.price <= p.po_price * 1.01
GROUP BY b.supplier_id, s.supplier_name
ORDER BY bills_with_small_extra DESC;

-- CHECK 7. Order made after the bill. Result: 8 bills; 3,86,861.80
SELECT b.bill_id,
       b.clean_po,
       b.bill_date,
       p.po_date,
       p.po_date - b.bill_date AS days_late,
       b.amount
FROM clean_bills b
JOIN purchase_orders p ON b.clean_po = p.po_no
WHERE p.po_date > b.bill_date
ORDER BY days_late DESC, b.bill_id;

-- CHECK 8. Goods arrived but not billed. Result: 11 orders; 3,44,340
SELECT p.po_no,
       p.supplier_id,
       g.last_received,
       g.accepted,
       p.po_price,
       g.accepted * p.po_price AS amount_we_owe
FROM purchase_orders p
JOIN (
    SELECT po_no,
           MAX(received_on) AS last_received,
           SUM(qty_received - qty_rejected) AS accepted
    FROM goods_received
    GROUP BY po_no
) g ON p.po_no = g.po_no
WHERE p.po_no NOT IN (
    SELECT clean_po
    FROM clean_bills
    WHERE clean_po IS NOT NULL
)
ORDER BY p.po_no;

-- CHECK 9. Bill missing from GSTR-2B. Result: 17 bills; GST 96,996.35
SELECT b.bill_id,
       s.supplier_name,
       b.supplier_bill_no,
       b.bill_date,
       b.gst
FROM clean_bills b
JOIN suppliers s ON b.supplier_id = s.supplier_id
LEFT JOIN gstr_2b t
       ON b.supplier_id = t.supplier_id
      AND UPPER(REGEXP_REPLACE(b.supplier_bill_no, '[^A-Za-z0-9]', '', 'g'))
        = UPPER(REGEXP_REPLACE(t.supplier_bill_no, '[^A-Za-z0-9]', '', 'g'))
WHERE t.line_no IS NULL
  AND (b.item_id IS NULL
       OR b.clean_po IN (SELECT po_no FROM goods_received))
ORDER BY b.gst DESC;

-- CHECK 10, part A. Wrong GST rate. Result: 6 bills; 12,324
SELECT b.bill_id,
       s.supplier_name,
       i.item_name,
       b.amount,
       b.gst AS gst_on_bill,
       t.gst AS gst_on_portal,
       ROUND(b.gst / b.amount * 100, 0) AS bill_rate,
       ROUND(t.gst / t.amount * 100, 0) AS portal_rate,
       b.gst - t.gst AS extra_gst
FROM clean_bills b
JOIN suppliers s ON b.supplier_id = s.supplier_id
JOIN gstr_2b t
  ON b.supplier_id = t.supplier_id
 AND UPPER(REGEXP_REPLACE(b.supplier_bill_no, '[^A-Za-z0-9]', '', 'g'))
   = UPPER(REGEXP_REPLACE(t.supplier_bill_no, '[^A-Za-z0-9]', '', 'g'))
LEFT JOIN items i ON b.item_id = i.item_id
WHERE b.gst <> t.gst
ORDER BY b.bill_id;

-- CHECK 10, part B. GST credit not allowed. Result: 6 bills; GST 10,800
SELECT b.bill_id,
       s.supplier_name,
       b.service,
       b.amount,
       b.gst
FROM clean_bills b
JOIN suppliers s ON b.supplier_id = s.supplier_id
WHERE s.supplies = 'Staff catering'
ORDER BY b.bill_date;

-- CHECK 11, part A. TDS cut, as a percentage. Result: 9 suppliers to review
SELECT s.supplier_id,
       s.supplier_name,
       s.supplier_type,
       s.tds_type,
       SUM(b.amount) AS total_billed,
       MAX(b.amount) AS biggest_bill,
       SUM(b.tds_cut) AS tds_cut,
       ROUND(SUM(b.tds_cut) / SUM(b.amount) * 100, 2) AS percent_cut
FROM clean_bills b
JOIN suppliers s ON b.supplier_id = s.supplier_id
WHERE s.tds_type <> 'None'
GROUP BY s.supplier_id, s.supplier_name, s.supplier_type, s.tds_type
ORDER BY s.supplier_id;

-- CHECK 11, part B. TDS due compared with TDS cut. Result: 3 suppliers wrong; net 13,550 short
SELECT supplier_id,
       supplier_name,
       total_billed,
       tds_cut,
       ROUND(total_billed * rate, 2) AS tds_due,
       ROUND(total_billed * rate, 2) - tds_cut AS difference
FROM (
    SELECT s.supplier_id,
           s.supplier_name,
           SUM(b.amount) AS total_billed,
           SUM(b.tds_cut) AS tds_cut,
           CASE
               WHEN s.tds_type = 'Contractor'
                    AND MAX(b.amount) <= 30000
                    AND SUM(b.amount) <= 100000 THEN 0
               WHEN s.tds_type = 'Contractor'
                    AND s.supplier_type = 'Individual' THEN 0.01
               WHEN s.tds_type = 'Contractor' THEN 0.02
               WHEN s.tds_type = 'Professional'
                    AND SUM(b.amount) > 50000 THEN 0.10
               WHEN s.tds_type = 'Technical service'
                    AND SUM(b.amount) > 50000 THEN 0.02
               WHEN s.tds_type = 'Rent of building'
                    AND MAX(b.amount) > 50000 THEN 0.10
               ELSE 0
           END AS rate
    FROM clean_bills b
    JOIN suppliers s ON b.supplier_id = s.supplier_id
    WHERE s.tds_type <> 'None'
    GROUP BY s.supplier_id, s.supplier_name, s.supplier_type, s.tds_type
) x
ORDER BY difference DESC;

-- CHECK 12. Same bill paid twice. Result: 4 bills; 2,26,206 extra
SELECT p.bill_id,
       s.supplier_name,
       COUNT(*) AS times_paid,
       MIN(p.paid_on) AS first_paid,
       MAX(p.paid_on) AS last_paid,
       SUM(p.amount) AS total_paid,
       SUM(p.amount) - MAX(p.amount) AS extra_paid
FROM supplier_payments p
JOIN suppliers s ON p.supplier_id = s.supplier_id
WHERE p.bill_id <> 'OPENING'
GROUP BY p.bill_id, s.supplier_name
HAVING COUNT(*) > 1
ORDER BY extra_paid DESC;

-- CHECK 13. Paid to an account that is not the supplier's. Result: 2 payments; 53,135.40
SELECT p.payment_no,
       p.paid_on,
       s.supplier_name,
       p.bill_id,
       p.amount,
       p.paid_to_account,
       s.bank_account AS correct_account
FROM supplier_payments p
JOIN suppliers s ON p.supplier_id = s.supplier_id
WHERE p.paid_to_account <> s.bank_account
ORDER BY p.paid_on;

-- CHECK 14. Supplier and staff member with the same bank account. Result: 5 payments; 2,19,019.80
SELECT s.supplier_id,
       s.supplier_name,
       st.staff_id,
       st.staff_name,
       st.department,
       p.payment_no,
       p.paid_on,
       p.amount
FROM suppliers s
JOIN staff st ON s.bank_account = st.bank_account
JOIN supplier_payments p ON p.supplier_id = s.supplier_id
ORDER BY p.paid_on;

-- CHECK 15, part A. Hotel above 4,500 a night. Result: 9 claims; 18,700
SELECT c.claim_no,
       st.staff_name,
       c.nights_or_km AS nights,
       c.amount,
       c.nights_or_km * 4500 AS allowed,
       c.amount - c.nights_or_km * 4500 AS refuse
FROM staff_claims c
JOIN staff st ON c.staff_id = st.staff_id
WHERE c.claim_type = 'Hotel'
  AND c.amount > c.nights_or_km * 4500
ORDER BY refuse DESC, c.claim_no;

-- CHECK 15, part B. Own car above 9 a km. Result: 7 claims; 2,018
SELECT c.claim_no,
       st.staff_name,
       c.nights_or_km AS km,
       c.amount,
       ROUND(c.amount / c.nights_or_km, 2) AS rate_claimed,
       c.nights_or_km * 9 AS allowed,
       c.amount - c.nights_or_km * 9 AS refuse
FROM staff_claims c
JOIN staff st ON c.staff_id = st.staff_id
WHERE c.claim_type = 'Own car'
  AND c.amount > c.nights_or_km * 9
ORDER BY refuse DESC, c.claim_no;

-- CHECK 15, part C. No bill, above 500. Result: 6 claims; 5,220
SELECT c.claim_no,
       st.staff_name,
       c.claim_type,
       c.paid_to,
       c.spent_on,
       c.amount AS refuse
FROM staff_claims c
JOIN staff st ON c.staff_id = st.staff_id
WHERE c.bill_attached = 'N'
  AND c.amount > 500
  AND c.claim_type <> 'Own car'
ORDER BY refuse DESC, c.claim_no;

-- CHECK 15, part D. Sent after 60 days. Result: 4 claims; 5,130
SELECT c.claim_no,
       st.staff_name,
       c.claim_type,
       c.spent_on,
       c.sent_on,
       c.sent_on - c.spent_on AS days_taken,
       c.amount AS refuse
FROM staff_claims c
JOIN staff st ON c.staff_id = st.staff_id
WHERE c.sent_on - c.spent_on > 60
ORDER BY days_taken DESC, c.claim_no;

-- CHECK 15, part E. Same bill claimed twice. Result: 6 claims; 3,910
SELECT a.claim_no AS first_claim,
       s1.staff_name AS first_person,
       b.claim_no AS second_claim,
       s2.staff_name AS second_person,
       b.paid_to,
       b.bill_no,
       b.amount AS refuse
FROM staff_claims a
JOIN staff_claims b
  ON a.paid_to = b.paid_to
 AND a.bill_no = b.bill_no
 AND a.sent_on < b.sent_on
JOIN staff s1 ON a.staff_id = s1.staff_id
JOIN staff s2 ON b.staff_id = s2.staff_id
ORDER BY b.claim_no;

-- CHECK 16, part A. Claims split to stay under 5,000. Result: 4 groups; 48,250
SELECT c.staff_id,
       st.staff_name,
       c.spent_on,
       c.paid_to,
       COUNT(*) AS claims,
       MAX(c.amount) AS biggest_claim,
       SUM(c.amount) AS total
FROM staff_claims c
JOIN staff st ON c.staff_id = st.staff_id
GROUP BY c.staff_id, st.staff_name, c.spent_on, c.paid_to
HAVING COUNT(*) > 1
   AND MAX(c.amount) < 5000
   AND SUM(c.amount) >= 5000
ORDER BY c.spent_on;

-- CHECK 16, part B. Approved their own claim. Result: 2 claims; 1,720
SELECT c.claim_no,
       st.staff_name,
       st.department,
       c.claim_type,
       c.paid_to,
       c.spent_on,
       c.amount
FROM staff_claims c
JOIN staff st ON c.staff_id = st.staff_id
WHERE c.approved_by = c.staff_id
   OR c.second_approval = c.staff_id
ORDER BY c.claim_no;

-- CHECK 17. Goods sent but not billed. Result: 13 orders; 1,14,520
SELECT o.order_no,
       c.customer_name,
       o.sent_on,
       o.qty_ordered,
       o.order_price,
       o.qty_ordered * o.order_price AS not_billed
FROM sales_orders o
JOIN customers c ON o.customer_id = c.customer_id
LEFT JOIN sales_invoices i ON o.order_no = i.order_no
WHERE i.invoice_no IS NULL
  AND o.sent_on <= '2026-09-30'
ORDER BY o.sent_on;

-- CHECK 18, part A. Billed at a price that is too low. Result: 17 invoices; 19,996
SELECT i.invoice_no,
       i.order_no,
       c.customer_name,
       i.qty_billed,
       o.order_price,
       i.price_billed,
       ROUND((o.order_price - i.price_billed) / o.order_price * 100, 0) AS percent_less,
       (o.order_price - i.price_billed) * i.qty_billed AS billed_less
FROM sales_invoices i
JOIN sales_orders o ON i.order_no = o.order_no
JOIN customers c ON i.customer_id = c.customer_id
WHERE i.price_billed < o.order_price
ORDER BY billed_less DESC, i.invoice_no;

-- CHECK 18, part B. Billed for too few items. Result: 10 invoices; 38,580
SELECT i.invoice_no,
       i.order_no,
       c.customer_name,
       o.qty_ordered,
       i.qty_billed,
       o.qty_ordered - i.qty_billed AS missing_qty,
       (o.qty_ordered - i.qty_billed) * o.order_price AS billed_less,
       SUM((o.qty_ordered - i.qty_billed) * o.order_price) OVER () AS total
FROM sales_invoices i
JOIN sales_orders o ON i.order_no = o.order_no
JOIN customers c ON i.customer_id = c.customer_id
WHERE i.qty_billed < o.qty_ordered
ORDER BY billed_less DESC, i.invoice_no;

-- CHECK 19. Order billed twice. Result: 4 invoices; 51,880
SELECT order_no,
       customer_name,
       invoice_no AS second_invoice,
       invoice_date,
       amount,
       SUM(amount) OVER () AS total
FROM (
    SELECT i.order_no,
           c.customer_name,
           i.invoice_no,
           i.invoice_date,
           i.amount,
           ROW_NUMBER() OVER (
               PARTITION BY i.order_no
               ORDER BY i.invoice_date, i.invoice_no
           ) AS copy_no
    FROM sales_invoices i
    JOIN customers c ON i.customer_id = c.customer_id
    WHERE i.order_no IS NOT NULL
) x
WHERE copy_no > 1
ORDER BY order_no;

-- CHECK 20. Billed before the goods left. Result: 7 invoices; 3,97,980
SELECT i.invoice_no,
       i.order_no,
       c.customer_name,
       i.invoice_date,
       o.sent_on,
       i.amount,
       SUM(i.amount) OVER () AS total
FROM sales_invoices i
JOIN sales_orders o ON i.order_no = o.order_no
JOIN customers c ON i.customer_id = c.customer_id
WHERE i.invoice_date <= '2026-09-30'
  AND o.sent_on > '2026-09-30'
ORDER BY i.invoice_no;

-- CHECK 21, part A. Receipts with no invoice number. Result: 13 receipts; 1,44,148.80
SELECT r.receipt_no,
       r.received_on,
       c.customer_name,
       r.amount,
       SUM(r.amount) OVER () AS total
FROM customer_receipts r
JOIN customers c ON r.customer_id = c.customer_id
WHERE r.invoice_no IS NULL
ORDER BY r.receipt_no;

-- CHECK 21, part B. Find the invoice for each one. Result: all 13 fit one unpaid invoice
SELECT r.receipt_no,
       c.customer_name,
       r.received_on,
       r.amount AS money_received,
       i.invoice_no AS matching_invoice,
       i.invoice_date,
       i.amount + i.gst AS invoice_total
FROM customer_receipts r
JOIN customers c ON r.customer_id = c.customer_id
LEFT JOIN sales_invoices i
       ON i.customer_id = r.customer_id
      AND i.amount + i.gst = r.amount
      AND i.invoice_date <= r.received_on
      AND i.invoice_no NOT IN (
          SELECT invoice_no
          FROM customer_receipts
          WHERE invoice_no IS NOT NULL
      )
WHERE r.invoice_no IS NULL
ORDER BY r.receipt_no;

-- CHECK 22. Receipts saved under the wrong customer. Result: 5 receipts; 1,06,695.60
SELECT r.receipt_no,
       r.invoice_no,
       c1.customer_name AS saved_under,
       c2.customer_name AS should_be,
       r.amount,
       SUM(r.amount) OVER () AS total
FROM customer_receipts r
JOIN sales_invoices i ON r.invoice_no = i.invoice_no
JOIN customers c1 ON r.customer_id = c1.customer_id
JOIN customers c2 ON i.customer_id = c2.customer_id
WHERE r.customer_id <> i.customer_id
ORDER BY r.receipt_no;

-- CHECK 23. Customers who pay a little less each time. Result: one customer, 11 times; 4,218.01
SELECT c.customer_id,
       c.customer_name,
       COUNT(*) AS times_short,
       ROUND(AVG((i.amount + i.gst - p.paid) / (i.amount + i.gst) * 100), 2) AS avg_percent_short,
       SUM(i.amount + i.gst - p.paid) AS total_short
FROM sales_invoices i
JOIN (
    SELECT invoice_no,
           SUM(amount) AS paid
    FROM customer_receipts
    WHERE invoice_no IS NOT NULL
    GROUP BY invoice_no
) p ON i.invoice_no = p.invoice_no
JOIN customers c ON i.customer_id = c.customer_id
WHERE p.paid < i.amount + i.gst
GROUP BY c.customer_id, c.customer_name
ORDER BY times_short DESC, total_short DESC;

-- CHECK 24, part A. A clean list of unpaid invoices. Result: 536 invoices; 90,83,343.01
CREATE VIEW open_invoices AS
SELECT *
FROM (
    SELECT x.invoice_no,
           x.customer_id,
           x.invoice_date,
           x.due_date,
           x.amount + x.gst - COALESCE(p.paid, 0) - COALESCE(m.paid, 0) AS still_owed
    FROM (
        SELECT i.*,
               o.sent_on,
               ROW_NUMBER() OVER (
                   PARTITION BY COALESCE(i.order_no, i.invoice_no)
                   ORDER BY i.invoice_date, i.invoice_no
               ) AS copy_no
        FROM sales_invoices i
        LEFT JOIN sales_orders o ON i.order_no = o.order_no
    ) x
    LEFT JOIN (
        SELECT invoice_no, SUM(amount) AS paid
        FROM customer_receipts
        WHERE invoice_no IS NOT NULL
        GROUP BY invoice_no
    ) p ON x.invoice_no = p.invoice_no
    LEFT JOIN (
        SELECT customer_id, amount AS paid
        FROM customer_receipts
        WHERE invoice_no IS NULL
    ) m ON p.invoice_no IS NULL
       AND x.customer_id = m.customer_id
       AND x.amount + x.gst = m.paid
    WHERE x.copy_no = 1
      AND (x.sent_on IS NULL OR x.sent_on <= '2026-09-30')
) y
WHERE still_owed > 0;

-- CHECK 24, part B. How late is the money? Result: 130 late invoices; 20,76,410.97
SELECT CASE
           WHEN due_date >= '2026-09-30' THEN '1. Not due yet'
           WHEN DATE '2026-09-30' - due_date <= 30 THEN '2. 1 to 30 days late'
           WHEN DATE '2026-09-30' - due_date <= 60 THEN '3. 31 to 60 days late'
           ELSE '4. More than 60 days late'
       END AS how_late,
       COUNT(*) AS invoices,
       SUM(still_owed) AS amount
FROM open_invoices
GROUP BY how_late
ORDER BY how_late;

-- CHECK 25. Customers over their credit limit. Result: 5 customers; 1,18,190.92 over
SELECT c.customer_id,
       c.customer_name,
       c.credit_limit,
       SUM(o.still_owed) AS still_owed,
       SUM(o.still_owed) - c.credit_limit AS over_limit,
       SUM(SUM(o.still_owed) - c.credit_limit) OVER () AS total
FROM open_invoices o
JOIN customers c ON o.customer_id = c.customer_id
GROUP BY c.customer_id, c.customer_name, c.credit_limit
HAVING SUM(o.still_owed) > c.credit_limit
ORDER BY over_limit DESC;

-- CHECK 26. Amount to set aside for doubtful customers. Result: 3,34,696.95
SELECT how_late,
       SUM(still_owed) AS amount,
       rate,
       ROUND(SUM(still_owed) * rate, 2) AS set_aside,
       SUM(ROUND(SUM(still_owed) * rate, 2)) OVER () AS total
FROM (
    SELECT still_owed,
           CASE
               WHEN DATE '2026-09-30' - due_date > 60 THEN 'More than 60 days late'
               ELSE '31 to 60 days late'
           END AS how_late,
           CASE
               WHEN DATE '2026-09-30' - due_date > 60 THEN 0.50
               ELSE 0.10
           END AS rate
    FROM open_invoices
    WHERE DATE '2026-09-30' - due_date > 30
) x
GROUP BY how_late, rate
ORDER BY how_late;

-- CHECK 27. What we owe suppliers. Result: 60,86,227.55, accounts show 61,31,227.55, gap 45,000 (journal MJ-031)
SELECT o.opening,
       b.bills,
       p.paid,
       o.opening + b.bills - p.paid AS we_owe
FROM (SELECT SUM(owed_on_1_april) AS opening FROM suppliers) o
CROSS JOIN (SELECT SUM(amount + gst - tds_cut) AS bills FROM supplier_bills) b
CROSS JOIN (SELECT SUM(amount) AS paid FROM supplier_payments) p;

-- CHECK 28. What customers owe us. Result: 96,14,177.81, accounts show 96,01,677.81, gap 12,500 (journal MJ-040)
SELECT i.billed,
       r.received,
       i.billed - r.received AS customers_owe
FROM (SELECT SUM(amount + gst) AS billed FROM sales_invoices) i
CROSS JOIN (SELECT SUM(amount) AS received FROM customer_receipts) r;

