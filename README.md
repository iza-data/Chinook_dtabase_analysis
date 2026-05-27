# Chinook Music Store — Sales Analysis Project

## Project Overview

End-to-end data analysis project based on the [Chinook database](https://github.com/lerocha/chinook-database) — a sample dataset modelling a digital music store with customers, invoices, tracks, albums, and artists across multiple countries.

The goal was to explore sales performance, identify key revenue drivers, and deliver actionable business insights through SQL analysis and an Excel dashboard.

---

## Key Business Questions Answered

- How did revenue evolve year-over-year and month-over-month?
- Which regions and countries generate the most revenue — and which are underperforming relative to their customer base?
- Who are the most valuable customers, and how can they be segmented?
- Which genres, artists, albums, and tracks drive the most sales?
- Are there high-potential markets with many customers but low revenue per customer?

---

## Key Findings

- **No consistent revenue growth** over the 5-year period (2009–2013). Revenue peaked in 2010 ($481), followed by two years of decline, with 2013 recording the worst result (−5.6% YoY) — a signal worth monitoring.
- **Europe accounts for ~48% of total revenue**, but is fragmented across many small markets. As a single country, the **USA is the top market** (~22% of total revenue).
- **Rock dominates genre sales** — generating more than twice the revenue of second-place Latin. TV Shows rank 5th despite low unit volume, due to a higher unit price ($1.99 vs $0.99).
- **Iron Maiden is the top artist** — 30% more revenue than second-place U2, with the largest track catalog (123 tracks).
- **All top 10 customers placed exactly 7 orders** — indicating a highly uniform customer base with no outlier "super buyers."
- Several countries show a **high customer count but low revenue per customer**, pointing to untapped monetisation potential.

---

## SQL Analysis

10 queries covering:

| # | Topic |
|---|-------|
| 1 | KPI — overall metrics (total revenue, AOV, order count, customer count) |
| 2 | Year-over-year (YOY) revenue comparison using `LAG()` |
| 3 | Month-over-month (MOM) revenue comparison using `LAG()` |
| 4 | Revenue by country and region (incl. revenue per customer) |
| 5 | Customer profile — CLV, AOV, annual revenue, ranking |
| 6 | Genre revenue with regional breakdown (pivot via `CASE WHEN`) |
| 7 | Artist revenue with regional breakdown (pivot via `CASE WHEN`) |
| 8 | Best-selling albums |
| 9 | Best-selling tracks |
| 10 | Media type revenue by country (pivot) |

**SQL techniques used:** `GROUP BY`, `JOIN`, `LEFT JOIN`, `CROSS JOIN`, CTE (`WITH`), window functions (`RANK()`, `LAG()`, `NTILE()`), `CASE WHEN` pivot, `NULLIF`, `STRFTIME`, subqueries, `ROUND`, `COUNT DISTINCT`.

---

## Dashboard (Excel)

An Excel dashboard summarising the most important findings:

- **KPI cards** — total revenue, number of customers, total orders, average order value
- **Revenue by year** — with YoY change and growth %
- **Revenue by region** — with percentage share and units sold
- **Top 10 customers** — ranked by total revenue
- **Top 8 genres** — by revenue and units sold
- **Top 10 artists** — by revenue, units sold, and catalog size
- **Business conclusions** — written directly on the dashboard

---

## Technologies

| Tool | Usage |
|------|-------|
| **SQL (SQLite)** | Data extraction, aggregation, trend analysis |
| **DataGrip** | SQL editor and query execution |
| **Excel** | Dashboard, pivot tables, conditional formatting, charts |

---

## Files

```
├── chinook_analysis.sql   # all SQL queries
├── chinook_analysis.xlsx  # Excel dashboard
└── README.md
```

---

## Data Source

[Chinook Database](https://github.com/lerocha/chinook-database) — open-source sample database representing a digital media store.
