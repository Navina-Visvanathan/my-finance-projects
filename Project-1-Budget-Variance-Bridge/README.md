# Project 1. Budget Variance Bridge

**We finished the year only 0.4% short of budget. Was that good work, or good luck?**

Independent project with simulated data | SQL Server, Google Sheets, Power BI

![Power BI report with four cards, a waterfall, a region table and a monthly line chart](images/00_power_bi_report.png)

*My finished Power BI report. The gap looks like 0.42%, but without currency it is 3.14%.*

## The project in one minute

Vaigai Core Systems is an invented company that sells banking software in four regions. Its budget for April 2025 to March 2026 was ₹4,625.5 lakh. It earned ₹4,606.0 lakh, so the year looks fine.

It was not fine. The rupee was weaker than planned, so foreign sales turned into more rupees. That gave the company ₹125.8 lakh it did nothing to earn. Take that away and the year was **3.14% short**.

## What I found

| Reason for the gap | ₹ lakh | In plain words |
| --- | --- | --- |
| Volume | +358.6 | Sold more units than planned |
| Mix | −425.0 | Too many cheap products, too few expensive ones |
| Price | −78.9 | Charged less than planned |
| Currency | +125.8 | A weaker rupee helped |
| **Total gap** | **−19.5** | **0.00 unexplained** |

- **Middle East is the biggest miss**, −110.9 lakh. It sold 16 Core Banking Suites against a plan of 34.
- **Europe hides a price problem.** Its total is on budget, but prices took away 59.0 lakh and currency gave back 81.0.
- **The price drop has a start date.** It began in October 2025, in two products.

---

# What I did, step by step

## Step 1. Load the five files

I loaded every column as plain text first, so that no row was lost or changed on the way in.

![Row counts of the five loaded tables](images/01_five_files_loaded.png)

*The row counts after loading: 1,568 sales rows, 240 budget rows, 96 exchange rates. They match the files.*

## Step 2. Look at the mess before cleaning it

![Region names written in many ways](images/02_messy_region_names.png)

*The same region is written in different ways, such as EU and Europe. I found 10 spellings for 4 regions. The lower table shows the sale status.*

I also found two date styles, prices with commas, 18 repeated rows, and 22 cancelled or test rows.

## Step 3. Clean the data

![A small table that translates region spellings](images/03_region_dictionary.png)

*I made a small dictionary table. If a new spelling appears, I add one row and don't touch the query.*

![The clean sales view](images/04_clean_view.png)

*The end of the clean view. It keeps one copy of each sale, keeps only posted sales, and turns text into dates and numbers. The raw table stays untouched.*

![Check showing 1,528 clean rows and no bad values](images/05_clean_check.png)

*My check after cleaning: 1,528 rows, with 0 bad dates, 0 bad regions and 0 bad prices.*

## Step 4. Split the gap into four reasons

I changed one thing at a time: first units, then price, then the exchange rate. This way nothing is counted twice.

![SQL view that calculates volume, mix, price and currency effects](images/06_bridge_view.png)

*The bridge view. In the names, `a` is actual, `b` is budget and `fx` is the exchange rate.*

![Bridge result with zero unexplained](images/07_bridge_result.png)

*The answer in ₹ lakh. The four reasons add up to the full gap, and the last column shows 0.00 unexplained.*

![Chart of the four reasons](images/chart_bridge.png)

*A chart of the same result.*

## Step 5. Find out where it happened

![Result by region](images/08_result_by_region.png)

*The same split by region. Middle East is far below budget, and Europe looks perfect only because currency helped. The red lines only mean the editor had not refreshed its list of tables. The query ran and gave the table below it.*

![The five biggest price drops](images/09_price_drop_found.png)

*The five biggest price problems. The top two are both in Europe, from October 2025.*

## Step 6. Test four forecasts before trusting one

I pretended not to know nine months of sales, let four methods guess them, and compared.

![Forecast methods in Google Sheets](images/10a_forecast_formulas.png)

*Each column is one method. The formula bar shows the winning one: last year's month, adjusted for recent growth.*

![Average error of each method](images/10b_forecast_result.png)

*The average errors are 33.1%, 18.3%, 20.0% and **7.9%**. I used the last method for April to June 2026: 313.9, 417.7 and 539.7 lakh.*

## Step 7. Build the Power BI report

![Links between the tables](images/11_table_links.png)

*The links between my tables. The small lists filter the big tables, never the other way round.*

![Measure for the gap without currency](images/12_measure_and_cards.png)

*The measure behind the most important card: the gap without currency luck.*

![Report filtered to Europe](images/13_europe_filter.png)

*The report with Europe selected. It is 0.07% above budget, but 5.70% short without currency.*

---

# What I would recommend

1. Report the gap with and without currency every month, so luck is not read as performance.
2. Ask who approved Europe's lower prices from October 2025.
3. Find out if the Middle East deals were lost or only delayed.

# Mistakes I made and fixed

- My first Power BI file had wrong links between tables. I deleted it and rebuilt it from the start.
- A total can be right and still tell the wrong story. I learnt to ask what is inside it.

# Limits

- The data is simulated and the company is invented.
- I can see when and where prices fell. The data does not say why.
- The forecast was tested on nine months only.

# Files

| File | What it is |
| --- | --- |
| [data](data) | Five CSV files: sales, budget, exchange rates, products, regions |
| [sql/budget_bridge.sql](sql/budget_bridge.sql) | All the queries, in order |
| [excel/Forecast_Test.xlsx](excel/Forecast_Test.xlsx) | The forecast test, with formulas |
| [powerbi/budget_bridge.pbix](powerbi/budget_bridge.pbix) | The Power BI report |

[Back to all projects](../README.md)
