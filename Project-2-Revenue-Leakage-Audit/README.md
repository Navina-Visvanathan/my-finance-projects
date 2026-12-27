# Project 2. Revenue Leakage Audit

**The work was done. Was it all billed?**

Independent project with simulated data | PostgreSQL, Google Sheets, Power BI

![Power BI report showing already lost, can recover, billed too little and billed too much](images/00_power_bi_report.png)

*My finished Power BI report. In the cards, 6.49M means ₹64.9 lakh that can still be billed.*

## The project in one minute

An invented software company has 46 contracts with banks and payment firms. Some pay by the hour and some pay a monthly fee. I worked out what every invoice **should** have been, compared it with what **was** billed, and gave each difference a reason.

The company billed **₹92.4 lakh too little** in one year. On 10 April 2026, **₹64.9 lakh could still be billed**. The other ₹27.4 lakh was already too late under the contracts.

**Revenue leakage** is money you earned but never asked for. It is like a restaurant that serves dessert and forgets to put it on the bill.

## What I found

| Reason | Cases | ₹ |
| --- | --- | --- |
| Work never billed | 23 | 64,44,260 |
| Old rate used | 48 | 11,12,720 |
| Expired discount still given | 18 | 8,09,990 |
| Price rise missed | 33 | 5,23,800 |
| Hours missed | 12 | 3,45,240 |
| **Billed too little** | **134** | **92,36,010** |
| Billed twice | 3 | −11,63,440 |
| Hours billed without approval | 6 | −1,46,160 |
| **Billed too much** | **9** | **−13,09,600** |

I kept the two totals apart. One is money to ask for. The other is money to give back.

![Chart of missed billing by cause](images/chart_causes.png)

*A chart of the result. Work that was never billed is 70% of the missing money.*

---

# What I did, step by step

## Step 1. Build the "should" list and compare it with the invoices

Checking invoices one by one can never find an invoice that was **not sent**. So I started from the approved hours and the contracts.

```sql
FROM v_should_time s
FULL JOIN v_billed b ON b.contract_id = s.contract_id
                    AND b.period_month = s.period_month AND b.role = s.role
```

I used `FULL JOIN` because it keeps both sides: work with no bill, and a bill with no approved work.

![List of billing mistakes in Google Sheets](images/01_leak_list.png)

*The start of the list of 143 cases, exported to Google Sheets. Each case has a contract, a month, a reason, an amount and the last day we may still bill it.*

## Step 2. Decide what to do first

![Days left and priority for each case](images/02_days_left_and_priority.png)

*I added Days left and Priority. Case 3, ₹5,07,000, has only 20 days left, so it is marked "This week".*

![Summary of cases by priority](images/03_summary.png)

*The summary of the work list. Only 21 cases, in the first two groups, hold ₹44.1 lakh.*

## Step 3. Check ten cases by hand

A query can run without an error and still be wrong. I picked ten cases that cover all seven kinds of mistake and worked each one out from the timesheet, the price and the invoice. **All ten matched.** Here are three of them.

**Case 1: an architect who was never billed**

![Approved hours of the architects](images/04_case1_timesheets.png)

*The hours in December. Leaving out the one row marked N (not billable), they come to 192 hours.*

![Price for an architect](images/05_case1_rate_card.png)

*The price. The rate from October 2025 is ₹4,700. So 192 × 4,700 = ₹9,02,400.*

![Invoice without an architect line](images/06_case1_invoice.png)

*The invoice. It has a Tester and a Consultant, but no Architect. The ₹9,02,400 was never billed.*

**Case 18: a cancelled invoice**

![An issued invoice and a cancelled invoice](images/07_case18_cancelled_invoice.png)

*Invoice IN1514 is cancelled, so it does not count. The issued one has no Tester line, so 108 approved Tester hours, ₹1,72,800, were never billed.*

**Case 2: the same work billed twice**

![Two invoices with the same lines](images/08_billed_twice.png)

*IN1200 and IN1512 have the same roles, hours and amounts, three days apart. The customer needs a credit note for ₹7,42,640.*

## Step 4. Build the Power BI report

![Chart of money billed too much](images/09_billed_too_much_chart.png)

*One chart from my report: money billed too much, by reason. The full report is at the top of this page.*

---

# What I would recommend

1. Bill the nine urgent cases first, starting with the ₹5.07 lakh that expires on 30 April.
2. Every month, compare approved hours and contracts with invoices **before** closing the month.
3. Load price rises and discount end dates into the billing system when a contract is signed.
4. Send the nine credit notes before the customers find the mistakes.

# What I learnt

- **Forgetting costs more than wrong prices.** Work never billed was 17% of the cases but 70% of the money.
- **Time is money here.** ₹27.4 lakh was lost only because nobody looked early enough.

# Limits

- The data is simulated and the clients are invented.
- "Can still bill" means the contract allows it. Nothing was recovered.
- I checked ten of the 143 cases by hand, not all of them.

# Files

| File | What it is |
| --- | --- |
| [data](data) | Six CSV files: clients, contracts, prices, timesheets, invoices, invoice lines |
| [sql/revenue_leakage.sql](sql/revenue_leakage.sql) | All the queries, in order |
| [excel/Leak_Register.xlsx](excel/Leak_Register.xlsx) | The 143 cases, the summary and my ten hand checks |

[Back to all projects](../README.md)
