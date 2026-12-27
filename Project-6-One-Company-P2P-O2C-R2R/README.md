# Project 6. One Company: P2P, O2C and R2R

**The draft profit was ₹23.3 lakh. After 32 checks, it was ₹20.7 lakh.**

Independent project with simulated data | PostgreSQL, Google Sheets

![Chart of how the corrections changed the profit](images/chart_profit_changes.png)

*A chart of the result: what moved the profit, in ₹ lakh.*

## The project in one minute

Tamarind Home is an invented company in Chennai. It buys kitchen appliances and sells them to shops. Its draft profit for April to September 2026 was ₹23,29,938.65. The question was: **is that number right?**

I followed the money through 13,589 rows in 13 tables. I ran 28 checks in SQL and did the last four in a spreadsheet.

| Part | What it means |
| --- | --- |
| **P2P**, purchase to pay | We order, goods arrive, the supplier bills us, we pay |
| **O2C**, order to cash | A customer orders, we send goods, we bill, they pay |
| **R2R**, record to report | We turn all of that into accounts and a profit |

## What I found

| | ₹ |
| --- | --- |
| **Draft profit** | **23,29,938.65** |
| Set aside for customers who may not pay | −3,14,696.95 |
| Sales corrections, less the cost of those goods | −64,444.00 |
| Estimates, depreciation and interest | −1,22,666.67 |
| Insurance not used yet, and shelves | +1,56,000.00 |
| Two journals without proof, reversed | +57,500.00 |
| Refused claims, packing materials and staff food | +29,108.00 |
| **Corrected profit** | **20,70,739.03** |

---

# Part 1. Purchase to pay: did we pay only what we should?

| Check | Question | Found | ₹ |
| --- | --- | --- | --- |
| 1 | Did we get what we ordered? | 36 orders differ | |
| 2 | Is a bill entered twice? | 9 bills | 2,07,288.48 |
| 3 | Were we billed for more than we accepted? | 18 orders | 1,28,803.97 |
| 4 | Is there a bill with no order, or no goods? | 13 bills | 4,86,370.00 |
| 5 | Is the price more than 1% above the order? | 14 bills | 31,255.35 |
| 6 | Does one supplier add a little every time? | 65 bills | 22,101.03 |
| 7 | Was the order made after the bill? | 8 bills | 3,86,861.80 |
| 8 | Did goods arrive with no bill? | 11 orders | 3,44,340.00 |
| 9 | Is a bill missing from the GST portal list? | 17 bills | 96,996.35 |
| 10 | Is the GST rate wrong, or the credit not allowed? | 12 bills | 23,124.00 |
| 11 | Did we hold back the right tax (TDS)? | 3 suppliers | 13,550.00 |
| 12 | Did we pay a bill twice? | 4 bills | 2,26,206.00 |
| 13 | Did money go to a wrong bank account? | 2 payments | 53,135.40 |
| 14 | Do a supplier and an employee share an account? | 5 payments | 2,19,019.80 |
| 15 | Which staff claims break the rules? | 32 claims | 34,978.00 |
| 16 | Did someone get around the approval rules? | 6 cases | 49,970.00 |

Don't add this column up. Some items are errors and some are only the size of the bills involved.

**The check I like most.** One bill was typed in two ways, `RHP-1657` and `RHP 1657`. A simple check found 0 repeats. After I removed dashes and spaces, it found 9.

```sql
SELECT supplier_id,
       UPPER(REGEXP_REPLACE(supplier_bill_no, '[^A-Za-z0-9]', '', 'g')) AS clean_no,
       COUNT(*) AS times
FROM supplier_bills
GROUP BY supplier_id, clean_no
HAVING COUNT(*) > 1;
```

**The finding that needs an investigation.** One supplier, Zenvista, uses the same bank account as an employee in Purchase. Its five bills have no purchase order and no record of goods. This is **not proof of fraud**. It is a strong reason to stop payments and look closer.

# Part 2. Order to cash: did we bill everything, and who owes us?

| Check | Question | Found | ₹ |
| --- | --- | --- | --- |
| 17 | Did we send goods and never bill? | 13 orders | 1,14,520.00 |
| 18 | Did we bill too little? | 27 invoices | 58,576.00 |
| 19 | Did we bill an order twice? | 4 orders | 51,880.00 |
| 20 | Did we bill before the goods left? | 7 invoices | 3,97,980.00 |
| 21 | Which receipts have no invoice number? | 13 receipts | 1,44,148.80 |
| 22 | Which receipts are under the wrong customer? | 5 receipts | 1,06,695.60 |
| 23 | Who pays a little less each time? | 1 customer, 11 times | 4,218.01 |
| 24 | How much is late? | 130 invoices | 20,76,410.97 |
| 25 | Who is over their credit limit? | 5 customers | 1,18,190.92 over |
| 26 | How much should we set aside? | 68 invoices | 3,34,696.95 |

**Sales in the wrong period.** Seven invoices were dated 30 September, but the goods left in October. That is ₹3,97,980 of October sales in the September result.

![Chart of unpaid invoices by days late](images/chart_ageing.png)

*A chart of check 24: what customers owe, by days late.*

# Part 3. Record to report: what is the real profit?

## Do the accounts agree with the lists?

![SQL result showing that we owe suppliers 6086227.55](images/02_check27_we_owe.png)

*Check 27. Our list says we owe suppliers ₹60,86,227.55. The accounts say ₹61,31,227.55. The gap is exactly 45,000.*

![SQL result showing that customers owe 9614177.81](images/03_check28_customers_owe.png)

*Check 28. Our list says customers owe ₹96,14,177.81. The accounts say ₹96,01,677.81. The gap is exactly 12,500.*

Each gap was one journal with no proof, and **the same person had prepared and approved it**. I reversed both.

## Correct the month-end mistakes

| Mistake | Effect on profit ₹ |
| --- | --- |
| July courier estimate never removed | +9,300.00 |
| September courier estimate entered backwards | −17,200.00 |
| September electricity missing | −42,500.00 |
| A full year of insurance counted in six months | +72,000.00 |
| Shelves recorded as a repair | +84,000.00 |
| September depreciation missing | −37,266.67 |
| September loan interest missing | −35,000.00 |

## Bring it all together

![Final trial balance in Google Sheets](images/04_final_trial_balance.png)

*My trial balance after 39 correcting entries. On the right, 0.00 shows that the accounts balance, and 2070739.03 is the corrected profit.*

**A second proof:** corrected trade receivables in the accounts are ₹90,83,343.01. The unpaid invoice list from SQL gives the same number.

---

# Mistakes I made and fixed

- I added up a column by hand and missed the rows below the screen. I got 6,288 and the answer was 19,996. After that I let SQL do the total.
- Then I added up a column that repeats the total in every row, and got four times the real answer. I learnt to ask what one row means before adding anything.

# What I would recommend

1. Stop payments to Zenvista and start a private investigation.
2. Recover the ₹2,26,206 paid twice.
3. Make the system reject a bill number that is the same after removing spaces and symbols.
4. Don't let one person prepare and approve the same journal.
5. Send the 13 missing invoices, and call customers who are more than 60 days late.

# Limits

- The data is simulated. The company, the people and the amounts are invented.
- Tax rules are simplified for practice.
- Nothing here proves that anyone did something wrong, and no money was recovered.
- I have screenshots of checks 27, 28 and the final accounts. For the other checks, this page shows the results in tables, and each query is in the SQL file.

# Files

| File | What it is |
| --- | --- |
| [data](data) | 13 tables as CSV files, and one SQL file that loads them all |
| [sql/checks_01_to_28.sql](sql/checks_01_to_28.sql) | The 28 checks, with the result of each one |
| [excel/Tamarind_Home_Half_Year_Close.xlsx](excel/Tamarind_Home_Half_Year_Close.xlsx) | The rules, posted journals, my 39 entries and the final trial balance |

I later worked through the same company again in a finance tool: [Project 7](../Project-7-Full-Finance-Cycle-in-RefinePoint).

[Back to all projects](../README.md)
