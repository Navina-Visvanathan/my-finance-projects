# My Finance Projects

**Eight finance projects, from raw data to a clear answer.** Click a project to see the question, my screenshots step by step, the result and the files.

All data is simulated and all companies are invented.

| No. | Project | The question | What I found | Tools |
| --- | --- | --- | --- | --- |
| 1 | [**Budget Variance Bridge**](Project-1-Budget-Variance-Bridge) | We missed the budget by only 0.4%. Was that good work or good luck? | Luck. Without a weaker rupee, the year was **3.14% short**. | SQL Server, Google Sheets, Power BI |
| 2 | [**Revenue Leakage Audit**](Project-2-Revenue-Leakage-Audit) | The work was done. Was it all billed? | The company billed **₹92.4 lakh too little**. ₹64.9 lakh could still be recovered. | PostgreSQL, Google Sheets, Power BI |
| 3 | [**Cash Matching and Collections**](Project-3-Cash-Matching-and-Collections) | Which payment belongs to which bill, and who do we call first? | **95.3%** of payments matched. 67.3% of the money owed was late. | PostgreSQL, Google Sheets, Power BI |
| 4 | [**USD Nostro Reconciliation**](Project-4-USD-Nostro-Reconciliation) | Our books and the bank differ by 232,375.80 dollars. Why? | Every dollar explained. **Difference left: 0.00**. | RefinePoint, Google Sheets |
| 5 | [**Three-Currency Nostro Reconciliation**](Project-5-Three-Currency-Nostro-Reconciliation) | Do our dollar, euro and pound accounts agree with the bank? | Pounds agreed to the penny and still **hid six open items**. | Google Sheets |
| 6 | [**One Company: P2P, O2C and R2R**](Project-6-One-Company-P2P-O2C-R2R) | Is the draft profit real? | It was **₹2.59 lakh too high**. | PostgreSQL, Google Sheets |
| 7 | [**Full Finance Cycle in RefinePoint**](Project-7-Full-Finance-Cycle-in-RefinePoint) | Can I run buying, selling, expenses and month end in one finance tool? | Yes, and it reached the **same profit** as Project 6. | RefinePoint |
| 8 | [**GST and TDS in RefinePoint**](Project-8-GST-and-TDS-in-RefinePoint) | Is the GST and TDS correct before we file? | GST to pay in cash is **₹6,58,824**. Two credit decisions I changed moved it by ₹41,400. | RefinePoint |

## A quick look

| Project 1: budget report in Power BI | Project 3: collections report in Power BI |
| --- | --- |
| [![Power BI budget report](Project-1-Budget-Variance-Bridge/images/00_power_bi_report.png)](Project-1-Budget-Variance-Bridge) | [![Power BI collections report](Project-3-Cash-Matching-and-Collections/images/00_power_bi_report.png)](Project-3-Cash-Matching-and-Collections) |
| **Project 4: proof to zero** | **Project 7: balances prepared with 0.00 unexplained** |
| [![Proof to zero in Google Sheets](Project-4-USD-Nostro-Reconciliation/images/06_proof_to_zero.png)](Project-4-USD-Nostro-Reconciliation) | [![Prepared balances in RefinePoint](Project-7-Full-Finance-Cycle-in-RefinePoint/images/23c_ten_accounts_prepared.png)](Project-7-Full-Finance-Cycle-in-RefinePoint) |
| **Project 8: a GST month ready to file** | **Project 8: tax our customers cut, checked against Form 26AS** |
| [![GST month ready to file in RefinePoint](Project-8-GST-and-TDS-in-RefinePoint/images/16_ready_to_file.png)](Project-8-GST-and-TDS-in-RefinePoint) | [![Form 26AS against Form 16A in RefinePoint](Project-8-GST-and-TDS-in-RefinePoint/images/23_26as_vs_16a.png)](Project-8-GST-and-TDS-in-RefinePoint) |

## What these projects cover

| Area | Projects |
| --- | --- |
| Budget variance and forecasting | 1 |
| Billing checks and revenue leakage | 2 |
| Accounts receivable, ageing, DSO and collections | 3, 6, 7 |
| Accounts payable, three-way match, GST and TDS checks | 6, 7 |
| Bank and nostro reconciliation | 4, 5 |
| Month-end close, accruals and journals | 6, 7 |
| GST returns, e-invoices, e-way bills and TDS compliance | 8 |

## What is in each folder

| Folder | What it holds |
| --- | --- |
| `images` | My screenshots of the work. Files that start with `chart_` are charts of the results. |
| `data` | The simulated data I worked on |
| `sql` | The queries |
| `excel` | The finished workbook, with formulas |
| `powerbi` | The Power BI file |

A project only has the folders it needs.
