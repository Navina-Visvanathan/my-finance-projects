# Project 4. USD Nostro Reconciliation

**Our books say one balance. The bank says another. Where did 232,375.80 dollars go?**

Independent project with simulated data | RefinePoint, Google Sheets

![Proof in Google Sheets that ends with a difference of zero](images/06_proof_to_zero.png)

*My proof. I start from our ledger, add every reason, and land exactly on the bank's figure. The difference is 0.*

## The project in one minute

Palar Commercial Bank is an invented Indian bank. It keeps a dollar account at Hudson, another invented bank, in New York. This is called a **nostro** account: our account, at your bank. On 31 March 2026 both records should agree. They didn't.

| | USD |
| --- | --- |
| Our ledger | 8,341,845.03 |
| Bank statement | 8,574,220.83 |
| **Gap** | **232,375.80** |

I compared 766 rows from both sides. **746 of them (97%) were paired**, 18 of those as suggestions to confirm, and I explained the other 20 one by one.

## What I found

| Finding | USD | What to do |
| --- | --- | --- |
| The bank paid the same payment twice | 48,250.00 | **Act today:** ask for one back |
| Money due on 4 March never arrived | 36,400.00 | Ask the bank to trace it |
| Two receipts from unknown senders | 25,249.00 | Hold them and ask. Send the 9,999.00 one to compliance |
| A payment written as money in | 18,600.00 | Correct our books by 37,200.00 |
| Two amounts with swapped digits | 1,800.00 and 5,400.00 | Correct our books |
| Bank charges and interest not in our books | −210.00 and +1,875.40 | Record them |
| Six payments still travelling | 331,224.40 | Wait. No action needed |

---

# What I did, step by step

## Step 1. Set up the first matching rule

I linked the reference, date and amount columns of both files. My first rule compared all three.

![First version of the matching rule](images/01_first_rule.png)

*My first version. The reference and date had to agree, but I had not made the amount (Field 4) mandatory. So 23 pairs with different amounts counted as "partly matched".*

![Result after making the amount mandatory](images/02_amount_made_mandatory.png)

*I made the amount mandatory. Now nothing is partly matched: 319 clean pairs, or 638 of 766 rows.*

## Step 2. Add looser rules for the rest

The final run used five rules, from strict to loose.

| Rule | What it accepts | Result |
| --- | --- | --- |
| 1. Perfect | Same reference, amount and day | 319 pairs |
| 2. Late date | Same reference and amount, up to 5 days apart | 14 pairs |
| 3. Bulk credit | One bank line equals several ledger lines | 8 groups, 30 ledger lines |
| 4. Fee taken | Same reference, up to 35 dollars short | 12 pairs |
| 5. No reference | Same amount, up to 2 days apart | 9 pairs, for a person to confirm |

Strict rules go first, so a loose rule can't take a pair that belongs to someone else.

![Chart of rows cleared by each rule](images/chart_matching_rules.png)

*A chart of the result: how many rows each rule cleared.*

## Step 3. Look at what is left

![List of unmatched rows in RefinePoint](images/03_twenty_unmatched.png)

*The final run: 728 rows matched and 20 unmatched, 10 on each side. The other 18 rows are the 9 pairs from rule 5. They count as suggestions until a person confirms them.*

![Details of one unmatched row](images/04_one_unmatched_item.png)

*One of them, PCB263069: the bank shows 18,600 going out. Our ledger had it as money coming in.*

## Step 4. Give every row a reason and an action

![Twenty rows with what happened and what to do](images/05_reasons_and_actions.png)

*The 20 rows in Google Sheets, with "What happened" and "What to do" for each one.*

Two small tricks that helped:

- **A wrong sign needs double the amount.** To turn +18,600 into −18,600, I take away 37,200.
- **If a difference divides by 9, two digits may be swapped.** 45,360 and 43,560 differ by 1,800, and 1,800 ÷ 9 = 200.

## Step 5. Prove it

I corrected our ledger to 8,327,646.43, then added the items that are only timing or the bank's problem. The result is the bank's exact balance. The proof is the image at the top of this page.

## Step 6. Write a short note for the manager

> **Subject: Hudson USD account, 31 March 2026**
>
> The bank shows 232,375.80 more than our ledger. Every dollar is explained and the difference is now zero.
>
> **Act today:** Hudson paid PCB263250 twice. We need 48,250.00 returned.
>
> **Chase:** 36,400.00 due on 4 March (PCB263365) has not arrived. Hudson should trace it.
>
> **Review:** Two receipts of 15,250.00 and 9,999.00 have no known sender. Hold them separately and pass the 9,999.00 to compliance.
>
> **Fix in our ledger:** Three entry mistakes, plus bank fees and interest not yet recorded.
>
> **No action:** Six payments worth 331,224.40 were sent on 30 and 31 March and should clear soon.

---

# What I learnt

- **The biggest amount is not the most urgent.** 331,224.40 needs no action. 48,250.00 needs a call today.
- **97% matched is not the end.** The value was in the last 20 rows.

# Limits

- The data is simulated and both banks are invented.
- One account, one currency, one month.
- The limits of 35 dollars and 5 days suit this data. A real bank would set its own.

# Files

| File | What it is |
| --- | --- |
| [data](data) | Our ledger (394 rows) and the bank statement (372 rows) |
| [excel/USD_Nostro_Result_and_Proof.xlsx](excel/USD_Nostro_Result_and_Proof.xlsx) | The full matching result, the 20 rows, the proof and the note |

[Back to all projects](../README.md)
