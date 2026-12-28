# Project 8. GST and TDS in RefinePoint: from e-invoices to a return that is ready to file

**The GST to pay in cash was ₹6,58,824. Without my two corrections to the credit, it would have been ₹41,400 too low.**

Independent project with simulated data | RefinePoint | December 2026

![September 2026 is ready to file](images/16_ready_to_file.png)

*The end of the GST part. September 2026 reached "Ready to file". I stopped there on purpose: this is a practice company, so nothing was filed.*

## The project in one minute

Nandavana Kitchenware Pvt Ltd is an invented company in Bengaluru. It makes mixers, pans and kitchen items. I took the role of its tax person and checked one month of GST (September 2026) and one quarter of TDS (July to September 2026) in RefinePoint.

| Part | The question | What I worked on |
| --- | --- | --- |
| **1. E-invoice and e-way bill** | Did every sale get its government number, and did every truck carry its paper? | 313 sales documents, 247 e-invoices, 62 e-way bills |
| **2. GSTR-1** | Did we report every sale correctly? | 312 rows in the first draft, 311 in the final one |
| **3. Purchases and credit** | How much GST can we take back? | 212 documents in GSTR-2B, 219 purchases |
| **4. GSTR-3B** | How much GST do we pay? | The monthly summary and its checks |
| **5. TDS** | Did we cut the right tax and pay it on time? | 182 deductions, 18 bank receipts, 30 suppliers |
| **6. Tax cut from us** | Did our customers report the tax they cut? | 12 customers, 32 entries in Form 26AS |

## What I found

| Finding | How many | ₹ |
| --- | --- | --- |
| Goods worth over ₹50,000 moved with no e-way bill | 5 | |
| Trips that ended after the e-way bill expired | 6 of 60 | |
| Errors in the first GSTR-1 draft | 9, then 0 | |
| Tax on sales missing from GSTR-1 | 3 sales | 26,496 |
| Credit waiting because suppliers did not report the bill | 8 bills | 22,433 |
| Bills on the portal that are not ours | 2 bills | 19,620 |
| Credit decisions I changed | 2 bills | 41,400 effect on cash |
| **GST to pay in cash** | | **6,58,824** |
| TDS errors | 21, then 0 | |
| TDS that was missing, and the interest on late tax | | 25,916 and 1,603 |
| TDS that customers cut but did not report | 3 customers | 6,082 |

## Contents

1. [E-invoice and e-way bill](#part-1-e-invoice-and-e-way-bill)
2. [GSTR-1](#part-2-gstr-1)
3. [Purchases and credit](#part-3-purchases-and-credit)
4. [GSTR-3B](#part-4-gstr-3b)
5. [TDS](#part-5-tds)
6. [Tax cut from us](#part-6-tax-cut-from-us)
7. [How I used RefinePoint](#how-i-used-refinepoint)
8. [What I learnt](#what-i-learnt)
9. [Still open](#still-open)

**About the images:** these are my own screenshots, cropped. Grey boxes hide names. Where I have no screenshot, I show a table and say so.

**Words used here**

| Word | Simple meaning |
| --- | --- |
| **IRN** | The number the government gives to an e-invoice |
| **E-way bill** | The paper a truck needs when goods are worth more than ₹50,000 |
| **GSTR-1** | The monthly list of our sales |
| **GSTR-2B** | The government's list of bills our suppliers reported |
| **GSTR-3B** | The monthly summary where GST is paid |
| **Credit (ITC)** | GST we paid on purchases and can take back |
| **TDS** | Tax we cut from a payment and give to the government |
| **Challan** | The bank receipt for that tax |
| **Form 26AS** | The government's list of tax that others cut from us |

---

# Part 1. E-invoice and e-way bill

## Step 1. Add the company

![Adding the GST registration](images/01_add_company.png)

*I added the company's GST number. The turnover box matters: above ₹5 crore, a sale to a business needs an e-invoice, so RefinePoint must check for one.*

## Step 2. Compare the books with the e-invoice list

I imported three lists: our sales register (313), the e-invoices from the government portal (247) and the e-way bills (62).

![25 findings in the first check](images/02_einvoice_findings.png)

*The first check gave 25 findings: 6 invoices with a missing or cancelled IRN, 8 e-way bill problems and 4 values that differ, plus some smaller ones. Each line says what is wrong, but not which side is right.*

## Steps 3 and 4. Decide which side is wrong

| Invoice (NK/26-27/) | What happened | The right action |
| --- | --- | --- |
| 1425, 1453, 1460, 1465 | Billing forgot the IRN | Get the IRN |
| 1376, 1416 | Cancelled on the portal, still in our books | Remove from the books |
| 1240, 1345 | Digits typed in the wrong order | Correct the books |
| 1357 | A real sale of ₹1,13,634 was never entered | Enter it |
| 1205 | IRN taken after 30 days | No correction. The 30-day limit is for companies at ₹10 crore and above, and this one is smaller |

**One alert was false.** Invoice 1345 showed "no e-way bill" because our books said ₹97,468. The real value is ₹33,748, below the ₹50,000 limit. When the value was corrected, the alert went away.

## Step 5. Did any truck arrive after its e-way bill expired?

An e-way bill is valid for one day for every 200 km. It works like a train ticket that is good for one journey only.

![Six trips ended after the e-way bill expired](images/05_eway_expiry.png)

*I built this check myself with one rule: "days after expiry" must not be above 0. 6 of 60 trips failed. Invoices 1470 and 1493 were the latest, by 3 days.*

## Step 6. Stop mistakes early, then load the corrected lists

![Eight new invoices checked before the portal sees them](images/06a_json_check.png)

*I checked 8 new October invoices before they would go to the portal. 6 had errors: for example, a PIN code without six digits, and the same GST number for buyer and seller. It is easier to correct these now than after the portal rejects them.*

![The September list after the corrections](images/06b_after_correction.png)

*September after the corrected files. Missing or cancelled IRNs went from 6 to 0. The e-way bill problems stay, because those goods have already moved. We can't make an old e-way bill now, so these must be reported.*

---

# Part 2. GSTR-1

Our buyers get their credit from this list. If we report a sale wrongly, our customer loses money.

## Step 7. Check the first draft

![First run with 11 errors](images/07a_gstr1_first_run.png)

*My first run showed 11 errors, but 4 of them were false. They are the sales to Whitefield Techzone, a buyer in a Special Economic Zone (SEZ). The file did not mark these sales as SEZ, so RefinePoint treated them as normal sales inside Karnataka.*

![Second run with 9 real errors](images/07b_gstr1_second_run.png)

*I did not want to work around wrong data. I loaded a file with the SEZ sales marked and ran the check again. Now there are 9 errors, and all are real. The false ones are gone, and two that were hidden appeared: invoice 1278 and credit note 055.*

| Document | What is wrong |
| --- | --- |
| 1343 | Entered twice, so we would pay the tax twice |
| 1203 | CGST and SGST for a buyer in another state. It should be IGST |
| 1216 | IGST for a buyer in our own state. It should be CGST and SGST |
| 1278 | CGST and SGST for an SEZ buyer. It is always IGST |
| 1417 | CGST and SGST are not equal |
| 1421 | The buyer's GST number is missing |
| 1481 | The buyer's GST number is not valid |
| 1352 | A large sale to a person in another state, put in the small-sales total |
| CN/055 | A credit note for a 2024-25 invoice, sent too late |

## Step 8. Is any sale missing?

Step 7 checks what is **in** the list. It can't see a sale that nobody put there. So I compared the list with our books.

![Choosing the GSTR-1 template](images/08a_template_picker.png)

*RefinePoint has ready templates for Indian tax. This one already knows the 4 matching rules and 5 checks, so I only had to give it the two files.*

![GSTR-1 against the sales register](images/08b_gstr1_vs_sales.png)

*476 of 570 records matched and 78 breaks were left. 60 of the 78 are small sales to people, which GSTR-1 shows as one total, so they are normal. The real problems are in the other 18.*

**Three sales were never reported:** invoices 1357, 1380 and 1437. The tax on them is 17,334 + 4,950 + 4,212 = **₹26,496**.

## Step 9. Load the corrected GSTR-1

![The corrected GSTR-1 has no errors](images/09_gstr1_clean.png)

*311 documents and 0 errors. The one warning says three invoice numbers are missing: 1310, 1376 and 1416. These are the cancelled invoices, so I accepted it with that reason.*

---

# Part 3. Purchases and credit

We can take back the GST we paid on purchases, but only if the supplier reported the bill and the law allows it.

## Step 10. Compare our purchases with GSTR-2B

![First match of purchases with GSTR-2B](images/10_gstr2b_first.png)

*392 of 429 records matched. RefinePoint counts both sides, so this is 196 pairs. The 29 breaks include wrong amounts, bill numbers typed wrongly, 2 bills booked twice and 4 bills we had forgotten to book.*

## Step 11. Work on the differences

![27 differences between books and portal](images/11_differences.png)

*I linked the match to the GST page, which turned it into a to-do list. "Not in books" means the supplier reported a bill that we don't have. "Not in GSTR-2B" means we have a bill that the supplier did not report. The yellow bar counts every GSTR-2B check in my practice account, not only this one.*

## Step 12. Match again with the corrected purchases

![Second match of purchases with GSTR-2B](images/12a_gstr2b_second.png)

*After the corrections, 420 of 431 records matched. That is 210 pairs, up from 196. Only 11 breaks are left.*

![The last 11 differences](images/12b_eleven_left.png)

*The 11 that stay open are real. Two bills on the portal are not ours, ₹19,620, so we must not claim them. Eight suppliers have not reported their bills, ₹22,433. The last one is a lawyer with no GST number, whose bill is never in GSTR-2B.*

## Step 13. Which credit does the law allow?

![Purchases sorted by credit rule](images/13_credit_check.png)

*RefinePoint sorted 219 purchases, with ₹7,56,308 of GST, into groups: eligible, blocked, reverse charge, unpaid for 180 days, too late, and not reported yet.*

## Step 14. Two results I changed

The tool decides from codes and words. It can't see what a bill is really for. This was the most useful step for me.

| Bill | The tool said | I decided | Why |
| --- | --- | --- | --- |
| **MIE/09/26**, factory rent, GST ₹21,600 | Blocked | **Eligible** | The factory is rented for business. That credit is allowed |
| **GB/26-27/077**, new office building, GST ₹63,000 | Eligible | **Blocked** | Credit is not allowed for constructing our own building |

![Both decisions saved](images/14a_two_decisions.png)

*The first two rows show "(decided)", which means a person made the decision and wrote a reason. Eligible credit fell from 6,43,260 to 6,01,860, and blocked credit rose from 40,150 to 81,550.*

![The findings on credit](images/14b_credit_findings.png)

*The list of credit findings. The only error is a bill from March 2025. Its last date for credit has passed, so the ₹7,560 is lost. I accepted it with that reason.*

---

# Part 4. GSTR-3B

## Step 15. How much do we pay?

![GSTR-3B prepared and checked](images/15_gstr3b.png)

*The tax on sales agrees with GSTR-1 on every line. The one "Short" result is 19,620. It is exactly the two bills that are not ours, so claiming less is correct.*

| | ₹ |
| --- | --- |
| Tax on sales | 12,60,684 |
| Tax we pay ourselves (reverse charge) | 12,575 |
| **Total GST to pay** | **12,73,259** |
| Credit from suppliers | 6,99,520 |
| Credit on reverse charge | 12,575 |
| Blocked credit | −81,550 |
| Given back, unpaid for 180 days | −16,110 |
| **Credit used** | **6,14,435** |
| **Cash to pay** | **6,58,824** |

**The proof:** 12,73,259 − 6,14,435 = **6,58,824**. Without Step 14, it would have been 6,17,424.

## Step 16. Is the month ready to file?

The first image on this page shows the result. 7 of the 10 steps are fully done. The other 3 have open items, which I list under [Still open](#still-open).

---

# Part 5. TDS

We owe a consultant ₹80,000. We cut 10%, pay ₹72,000, and give ₹8,000 to the government in the consultant's name. If we cut too little, **we** must pay the rest with interest.

*A note on names: the Income-tax Act, 2025 applies from 1 April 2026 and gives these sections new numbers. RefinePoint still shows the older names, such as 194C, 24Q and 26Q, so I use them here.*

## Step 17. Load the suppliers

![Importing 30 suppliers](images/17_import_vendors.png)

*I imported 30 suppliers with their PAN (tax number) and TDS section. The section tells RefinePoint what each supplier does, so it can say when the wrong rate was used.*

## Step 18. Check three months of TDS

![The two TDS files are loaded](images/18a_tds_loaded.png)

*Two files went in: 182 deductions and 18 bank receipts. Only 12 receipts show here, because the other 6 were paid in October and belong to the next quarter.*

![First TDS result](images/18b_tds_first.png)

*The first result: tax was short by ₹50,220, and ₹13,754 looked as if it was never paid to the government.*

| Result | Payments |
| --- | --- |
| Correct | 156 |
| Too little cut | 8 |
| Nothing cut | 4 |
| No valid PAN | 2 |
| Too much cut | 1 |
| Section differs | 5 |
| Below the yearly limit | 6 |

*(Table made from RefinePoint data, not a screenshot.)*

## Step 19. Look at the whole year, not one quarter

For contractors there is a yearly limit of ₹1,00,000. The tool must see April to June too, or it thinks the year began in July.

![April to June loaded](images/19a_q1.png)

*I added 89 deductions from April to June. Nothing is short in that quarter.*

![The shortfall with the full year](images/19b_tds_full_year.png)

*Back in July to September, the shortfall rose from 50,220 to 50,870. Balaji Electrical Works looked safe before. But 48,000 in the first quarter plus 65,000 in the second is 1,13,000, which is over the limit.*

## Step 20. Check for a lower-rate certificate

![The shortfall after the certificate](images/20_certificate.png)

*Bluehill Engineering has a certificate that allows 1% instead of 2%. I put that rate on the supplier's page, and three false alerts went away. The shortfall fell from 50,870 to 44,520. This page still shows 21 errors in total.*

## Step 21. Did the tax reach the government?

![The list of TDS problems](images/21_problems.png)

*I sorted the 62 findings by supplier. Many are one event: the July tax for 32 payments was paid on 18 August and not by 7 August. Sri Manjunatha's bill BV/2137 has no challan details, so it looks unpaid.*

| Challan | Problem | Reason |
| --- | --- | --- |
| 41051 | Paid 11 days late | A real delay. Interest is about ₹886 |
| 41102 | Used 1,072 more than was paid | One bill was entered twice |
| 41170 | Used 576 more than was paid | Tax was cut but never paid |
| 41187 | 12,000 not used | A bill has the wrong challan number, 41178 |

*(Table made from RefinePoint data, not a screenshot.)*

**No money was missing in the ₹13,754.** It was one wrong challan number (12,000) and one blank one (1,754).

## Step 22. Load the corrected TDS

![TDS after the corrections](images/22_tds_corrected.png)

*After the corrected files: short 0, not deposited 0, and 0 errors. The 37 warnings stay because they are true or harmless. 33 are late payments, 3 are bills split into two equal rows, and 1 says the return date has passed.*

**The shortfall was 44,520, but only 25,916 had to be paid.** Two suppliers had no valid PAN, so the tool used a 20% rate. When the correct PANs came, ₹19,180 of the shortfall went away. Then I added the ₹576 that was cut but never paid.

44,520 − 19,180 + 576 = **₹25,916**, plus interest of ₹1,603.

---

# Part 6. Tax cut from us

Hotels, hospitals and schools pay this company to service kitchen machines, and they cut TDS from the payment. We get it back only if they report it.

## Step 23. Government list against certificates

![Form 26AS against Form 16A](images/23_26as_vs_16a.png)

*Form 16A is the customer's promise, and Form 26AS is the proof. 8 of 12 customers agree. Dakshin Caterers gave a certificate for 4,358, but the government has no record of it.*

## Step 24. Government list against our books

![Form 26AS matched with the books](images/24a_recon.png)

*Step 23 compares totals. This match compares each entry, so I know which bill to ask about. 60 of 67 records matched, which is 30 pairs, and 6 breaks are left.*

![The six differences](images/24b_final.png)

*The six differences on the TDS page. Four bills are missing from Form 26AS, one amount differs, and one entry from Lakeside Resorts is missing from our own books. Together they are 4,756.*

**The full gap is explained:**

| | ₹ |
| --- | --- |
| Tax in our books | 42,902 |
| Dakshin, 3 bills not reported | −4,358 |
| Garden City, 1 bill not reported | −1,524 |
| Imperial, reported too low | −200 |
| Lakeside, missing in our books | +1,326 |
| **Form 26AS** | **38,146** |

---

# How I used RefinePoint

| Feature | What I used it for |
| --- | --- |
| **E-invoice and e-way bill** | Comparing the books, the IRN list and the e-way bills. Checking new invoices before upload |
| **GST compliance** | GSTR-1 checks, credit rules, GSTR-3B and the filing checklist |
| **Reconciliations** | Matching two files with India tax templates, and one check I built from scratch |
| **Linked reconciliations** | Turning a match into a to-do list on the tax page |
| **Decisions and accepted findings** | Changing a result, or keeping it, with a written reason |
| **TDS** | Rates, yearly limits, PAN, challans, returns and Form 26AS |

For each part I did the same thing: load the first files, run the checks, find the reason for each difference, load the corrected files, and run the checks again.

# What I learnt

1. **Bad data gives wrong answers in both directions.** One missing SEZ mark created 4 false errors and hid 2 real ones.
2. **A tool finds a difference. A person decides what it means.** My two credit decisions changed the cash by ₹41,400.
3. **Zero errors is not the only goal.** Some items must stay open, because they are true.
4. **Look at the whole year.** A supplier can be under the limit in one quarter and over it for the year.

# Still open

- **Nothing was filed or paid.** The month is only marked "Ready to file", and no return or payment went to the government.
- 7 e-way bills are missing or cancelled, and 2 show a different value from the invoice. They need to be reported.
- 11 GSTR-2B differences: 8 suppliers must report their bills, 2 bills are not ours, and 1 is normal.
- 3 customers must correct their TDS returns, and Kshema Hospitals must send a certificate.
- Leela Marketing had ₹1,500 too much tax cut. It can claim this in its own tax return.

# Files

| Folder | What is inside |
| --- | --- |
| [data/1_Einvoice_and_Eway](data/1_Einvoice_and_Eway) | E-invoices, e-way bills, delivery dates and the 8 new invoices |
| [data/2_GST_sales](data/2_GST_sales) | Sales registers and GSTR-1 drafts, before and after |
| [data/3_GST_purchases](data/3_GST_purchases) | GSTR-2B and purchase registers, before and after |
| [data/4_TDS](data/4_TDS) | Suppliers, deductions and challans, before and after |
| [data/5_Tax_credits](data/5_Tax_credits) | Form 26AS, Form 16A and our own TDS list |
| [images](images) | The screenshots on this page |

All companies, people, tax numbers and amounts are invented. Tax rules are simplified for practice, and a tax adviser should confirm real cases.

[Back to all projects](../README.md)
