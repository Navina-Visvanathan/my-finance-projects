# Project 5. Three-Currency Nostro Reconciliation

**One account agreed to the penny. It was hiding six open items.**

Independent project with simulated data | Google Sheets formulas

![Chart of six pound items that cancel each other to zero](images/chart_gbp_hidden_items.png)

*A chart of the result. The pound account had a gap of 0.00, but six items were hidden behind it.*

## The project in one minute

Palar Commercial Bank is an invented Indian bank. It keeps dollars, euros and pounds at Northgate, an invented bank in London. I compared 264 rows in our ledger with 253 rows from the bank for April 2026, using only spreadsheet formulas.

| Currency | Our ledger | Bank | Gap | Left after my findings |
| --- | --- | --- | --- | --- |
| USD | 4,905,303.90 | 4,903,888.83 | −1,415.07 | **0.00** |
| EUR | 2,946,771.72 | 2,909,040.08 | −37,731.64 | **0.00** |
| GBP | 2,004,739.86 | 2,004,739.86 | 0.00 | **0.00** |

I wrote down 28 findings. Together they explain all three gaps.

## What I found: the urgent items

| Item | Amount | What happened | What to do |
| --- | --- | --- | --- |
| Ashcombe Ltd | GBP −12,480.00 | An unknown company took money | Dispute it with the bank today |
| PCB264224 | USD −22,640.00 | The bank paid it twice | Ask for one back |
| PCB264029 | USD −73,600.00 | Receipt missing for 23 days | Ask for proof and trace it |
| PCB262874 | USD −8,300.00 | Receipt missing for 63 days | Ask for proof and tell the manager |
| PCB264102 | USD −73,600.00 | A payment written as money in | Correct our entry |
| PCB264141 | USD +64,200.00 and EUR −64,200.00 | Written in the wrong currency | Move it to USD |
| PCB264043 | EUR −31,950.00 | Written twice | Remove one entry |

The other findings are in the workbook, in the tab "My findings".

---

# What I did, step by step

## Step 1. Measure the gap

![Opening and closing balances with the gap for each currency](images/01_three_gaps.png)

*Bank minus ledger for each currency. I kept this direction in every step.*

## Step 2. Make both sides look the same

The bank shows money in and money out in two columns, with no plus or minus.

![My first formula with the wrong sign](images/02_wrong_sign_mistake.png)

*My first try was wrong. I typed debit minus credit, so a payment going out showed as plus.*

![The corrected formula](images/03_sign_corrected.png)

*Corrected. Money out is now minus and money in is plus, the same as our ledger.*

Then I pulled our payment number out of the bank's text.

![Formula that finds the payment number](images/04_clean_reference.png)

*The formula finds six digits in a row and puts PCB in front. Two rows show an error because the bank gave no number. I then used `IFERROR` to show NO REF there.*

## Step 3. Check each of our rows against the bank

![A formula placed in the wrong tab](images/05_formula_in_wrong_tab.png)

*Another mistake: I put this formula in the Bank tab, not the Ledger tab, and every answer was 0. If every row gives the same answer, check the formula first.*

![Amount found at the bank for each ledger row](images/06_bank_amount.png)

*In the right tab. `SUMIF` adds up everything the bank has for that number, so a payment made in two parts still adds up.*

![Status of each row](images/07_status_column.png)

*Each row now has a status: Matched, Not found, Likely fee or Check.*

| Status | Rows |
| --- | --- |
| Matched | 205 |
| Not found | 41 |
| Likely fee | 12 |
| Check | 6 |

![Six rows to check](images/08_six_to_check.png)

*The six rows marked Check. They include a wrong sign, swapped digits, a returned payment and one the bank paid twice.*

## Step 4. Explain the 41 rows not found

![Six bulk payments that agree](images/09_bulk_credits.png)

*The bank paid some of our entries together as one line. These six groups explain 25 rows, all with a difference of 0.*

![Formula that finds payments without a number](images/10_missing_references.png)

*Eight more were at the bank without a number. I found them by currency and amount.*

![Eight rows still open](images/11_eight_left.png)

*Eight rows left. One was March interest and one had a swapped payment number, so six were truly open.*

## Step 5. Look from the bank's side

![How often each bank row appears in our ledger](images/12_bank_side_check.png)

*Our list can't show what only the bank knows, so I turned the question round. A 0 means we don't have it. This is how I found the Ashcombe debit of GBP 12,480.*

## Step 6. The proof that failed

![First proof with amounts still unexplained](images/13_first_proof.png)

*I expected three zeros. USD 64,200 and EUR −96,150 were still a mystery.*

The errors had to be in rows I had already marked as fine. Two more checks found them:

- **Is it in the same currency?** PCB264141 had the right number and amount, but we wrote it in euros and the bank has it in dollars.
- **Did we write it twice?** PCB264043 was in our books two times.

After I added these findings, **all three currencies came to 0.00**. You can see it in the Balances tab of the workbook.

---

# What I learnt

1. **Zero does not mean clean.** Pounds had no gap and six open items.
2. **Matched is not enough.** The number and amount can agree and the currency can still be wrong.
3. **A proof that fails is useful.** The 64,200 told me where to look.

# Limits

- The data is simulated and both banks are invented.
- Reasons marked "likely" are not confirmed.
- Two receipts of EUR 18,500 on the same day are right in total, but I can't tell which is which.

# Files

| File | What it is |
| --- | --- |
| [excel/Nostro_Three_Currencies_Apr2026.xlsx](excel/Nostro_Three_Currencies_Apr2026.xlsx) | The data, my formulas, the 28 findings and the final proof |

[Back to all projects](../README.md)
