# Project 3. Cash Matching and Collections

**Which payment belongs to which bill, who still owes us, and who should we call first?**

Independent project with simulated data | PostgreSQL, Google Sheets, Power BI

![Power BI report with DSO, total owed, match rate, late percentage, ageing chart and call list](images/00_power_bi_report.png)

*My finished Power BI report. 102.38M means ₹10.24 crore owed, and 67.30% of it is late.*

## The project in one minute

An invented company sent 860 bills to 40 customers. 556 payments arrived at the bank, many with unclear text such as "PAYMENT" or "MAR SETTLEMENT". Until each payment is linked to a bill, nobody knows who really owes money.

I used four matching rules in SQL. They matched **530 of 556 payments (95.3%)** and left 26 for a person to check. Then I measured how late the money was and built a call list.

## What I found

| Question | Answer |
| --- | --- |
| Payments matched | 530 of 556, or 95.3% |
| Money still owed | ₹10.24 crore, in 298 bills |
| How much is late | 67.3% |
| DSO (days of sales stuck with customers) | 116.4 days |
| Money that may never arrive | About ₹1.09 crore |
| Customers we should **not** call yet | 2, because their money may already be in our bank |

---

# What I did, step by step

## Step 1. Load the files and clean the payments

![Row counts of the five tables](images/01_five_files_loaded.png)

*The five tables after loading. Nine of the 565 bank lines had arrived twice, so 556 payments were left.*

## Step 2. Match payments with the strictest rule first

| Rule | What must be true |
| --- | --- |
| 1 | Bill number, customer and amount all agree |
| 2 | Bill number and customer agree, but the money is short |
| 3 | No usable bill number. Customer and amount fit only one bill |
| 4 | No bill number. Only one pair of bills adds up to the amount |

It is like a jigsaw. You place the pieces you are sure of first, and then fewer pieces are left to confuse you.

![First result of the four rules](images/02_first_match_result.png)

*My first result: 535 payments matched, or 96.2%, and 21 left for a person.*

![Reasons for the payments left over](images/03_first_left_overs.png)

*The 21 left over, with a hint for each group.*

## Step 3. Question my own matches

I read the bank text behind rule 3. Five payments said "AS AGREED LESS DEDUCTION". That means the customer paid **less** than the bill, but my rule had found a bill that fitted **in full**. Both can't be true, so I removed those five.

![Result after my review](images/04_after_my_review.png)

*After my review, rule 3 went from 93 to 88 and 26 payments went to a person. The match rate fell from 96.2% to 95.3%. I prefer a lower score that I can defend.*

## Step 4. Find out how late the money is

![Unpaid bills by days late](images/05_ageing.png)

*Unpaid bills on 31 March 2026, by days late. The first row, hidden behind a small pop-up, is "Not due yet". 98 bills are more than 90 days late.*

![Expected loss result](images/06_expected_loss.png)

*Older money is less likely to arrive, so each age group has its own loss rate. The total is ₹1,09,31,621. These rates are practice numbers.*

![DSO result](images/07_dso.png)

*DSO is 116.4 days: money owed, divided by the sales of the last 90 days, times 90.*

## Step 5. Decide who to call first

I ranked customers by amount **and** risk, not only by the biggest debt.

![Call list of customers](images/08_call_list.png)

*The top of my call list. It also shows money we hold from a customer that is not matched yet.*

## Step 6. Build a call card in Google Sheets

![Call card for Palmgrove Bank](images/09_call_card_full.png)

*I pick a customer and the card shows what to say. Palmgrove looks ₹6,70,240 late, but we also hold ₹6,70,240 of its money. So the card says **STOP: match their money first**.*

The box on the right answers another question: collecting 15 days sooner would put about ₹1.32 crore in the bank.

---

# A mistake I found and fixed

![Power BI report with a wrong match rate of 99.62%](images/10_wrong_match_rate.png)

*When I clicked Palmgrove, the match rate jumped to 99.62%. That made no sense for one customer. Power BI had linked two tables by itself, and the link filtered only part of the sum. I learnt to click around and test a report, not only look at it.*

# What I would recommend

1. Match the money we hold for Palmgrove and Deccan Star before anyone calls them.
2. Call the first ten customers on the list. They hold 68% of the late money that is not disputed.
3. Ask customers to write the bill number on every payment.

# Limits

- The data is simulated and the customers are invented.
- 95.3% is how much was matched. It is not proof that every match is right.
- The loss rates are practice numbers. A real company would use its own history.

# Files

| File | What it is |
| --- | --- |
| [data](data) | Five CSV files: customers, payer names, invoices, bank receipts, disputes |
| [sql/cash_matching.sql](sql/cash_matching.sql) | All the queries, in order |
| [excel/Call_Card.xlsx](excel/Call_Card.xlsx) | The call card, call list and unpaid bills. The bill list on the card works best in Google Sheets. |

[Back to all projects](../README.md)
