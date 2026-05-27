/* ============================================================
   CHINOOK MUSIC STORE — SALES ANALYSIS
   Database: Chinook (SQLite)
   ============================================================

   TABLE OF CONTENTS:
   1. KPI        — overall sales metrics
   2. YOY        — year-over-year revenue comparison
   3. MOM        — month-over-month revenue comparison
   4. Geography  — revenue by country and region
                   (incl. high-customer / low-revenue markets)
   5. Customers  — full customer profile (CLV, AOV, ranking)
   6. Genres     — revenue by genre with regional breakdown
   7. Artists    — revenue by artist with regional breakdown
   8. Albums     — best-selling albums
   9. Tracks    — best-selling tracks
   10. Media     — media type revenue by country (pivot)
   ============================================================ */


-- ============================================================
-- 1. KPI — OVERALL SALES METRICS
-- ============================================================
-- Core metrics covering the entire period of store activity

SELECT
    SUM(Total)                                              AS total_revenue
    ,ROUND(AVG(Total), 2)                                   AS avg_order_value           -- AOV
    ,COUNT(InvoiceId)                                       AS total_orders
    ,COUNT(DISTINCT CustomerId)                             AS total_customers
    ,ROUND(SUM(Total) / COUNT(DISTINCT CustomerId), 2)      AS avg_revenue_per_customer  -- total revenue / unique customers
FROM invoices;


-- ============================================================
-- 2. YOY — YEAR-OVER-YEAR REVENUE COMPARISON
-- ============================================================
-- Compares each year's revenue to the previous year
-- LAG() looks back one row (= one year) in the ordered result set

WITH yearly AS (
    SELECT
        STRFTIME('%Y', InvoiceDate)     AS year
        ,COUNT(*)                       AS invoice_count
        ,SUM(Total)                     AS revenue
    FROM invoices
    GROUP BY year
)
SELECT
    year
    ,ROUND(revenue, 2)                                                              AS revenue
    ,ROUND(revenue - LAG(revenue) OVER (ORDER BY year), 2)                         AS yoy_change
    ,ROUND((revenue * 1.0 / LAG(revenue) OVER (ORDER BY year) - 1) * 100, 2)      AS yoy_growth_pct
FROM yearly
ORDER BY year;


-- ============================================================
-- 3. MOM — MONTH-OVER-MONTH REVENUE COMPARISON
-- ============================================================
-- Compares each month's revenue to the previous month
-- LAG() looks back one row (= one month) in the ordered result set

WITH monthly AS (
    SELECT
        STRFTIME('%Y-%m', InvoiceDate)  AS year_month
        ,COUNT(*)                       AS invoice_count
        ,SUM(Total)                     AS revenue
    FROM invoices
    GROUP BY year_month
)
SELECT
    year_month
     ,invoice_count
    ,ROUND(revenue, 2)                                                                  AS revenue
    ,ROUND(revenue - LAG(revenue) OVER (ORDER BY year_month), 2)                       AS mom_change
    ,ROUND((revenue * 1.0 / LAG(revenue) OVER (ORDER BY year_month) - 1) * 100, 2)    AS mom_growth_pct
FROM monthly
ORDER BY year_month;


-- ============================================================
-- 4. GEOGRAPHY — REVENUE BY COUNTRY AND REGION
-- ============================================================
-- Revenue, percentage share, units sold and avg unit price per country
-- Also flags markets with many customers but low revenue per customer
-- CTE calculates total revenue; CROSS JOIN attaches it to every row

WITH total_revenue AS (
    SELECT SUM(ii.Quantity * ii.UnitPrice) AS total
    FROM invoice_items ii
)
SELECT
    i.BillingCountry                                                AS country
    ,CASE
        WHEN i.BillingCountry IN ('USA', 'Canada')                  THEN 'North America'
        WHEN i.BillingCountry IN ('Chile', 'Brazil', 'Argentina')   THEN 'South America'
        WHEN i.BillingCountry = 'Australia'                         THEN 'Australia'
        WHEN i.BillingCountry = 'India'                             THEN 'Asia'
        ELSE 'Europe'
    END                                                             AS region
    ,COUNT(DISTINCT i.CustomerId)                                   AS customer_count
    ,SUM(ii.Quantity * ii.UnitPrice)                                AS revenue
    ,ROUND(SUM(ii.Quantity * ii.UnitPrice) / pt.total * 100, 2)    AS revenue_share_pct
    ,SUM(ii.Quantity)                                               AS units_sold
    ,ROUND(SUM(ii.Quantity * ii.UnitPrice) / SUM(ii.Quantity), 2)  AS avg_unit_price
    ,ROUND(SUM(ii.Quantity * ii.UnitPrice)
        / COUNT(DISTINCT i.CustomerId), 2)                          AS revenue_per_customer  -- low value = high-potential market
FROM invoices i
JOIN invoice_items ii   ON i.InvoiceId = ii.InvoiceId
CROSS JOIN total_revenue pt
GROUP BY i.BillingCountry, region
ORDER BY revenue DESC;


-- ============================================================
-- 5. CUSTOMERS — FULL PROFILE (CLV, AOV, RANKING)
-- ============================================================
-- Complete customer view: purchase history, value, activity, and ranking
-- years_active: +1 to avoid zero for customers who only bought in one year
-- CLV (Customer Lifetime Value): AOV × number of orders
-- annual_revenue: total revenue / years active

WITH customers_base AS (
    SELECT
        c.CustomerId
        ,c.FirstName || ' ' || c.LastName                                           AS customer_name
        ,c.Country                                                                  AS country
        ,MAX(STRFTIME('%Y-%m', i.InvoiceDate))                                      AS last_order_date
        ,COUNT(i.InvoiceId)                                                         AS order_count
        ,SUM(i.Total)                                                               AS total_revenue
        ,ROUND(AVG(i.Total), 2)                                                     AS aov                  -- Average Order Value
        ,MAX(STRFTIME('%Y', i.InvoiceDate))
            - MIN(STRFTIME('%Y', i.InvoiceDate)) + 1                                AS years_active         -- +1 prevents zero for single-year customers
    FROM customers c
    JOIN invoices i ON c.CustomerId = i.CustomerId
    GROUP BY c.CustomerId, c.FirstName, c.LastName, c.Country
)
SELECT
    *
    ,ROUND(total_revenue * 1.0 / NULLIF(years_active, 0), 2)   AS annual_revenue   -- NULLIF guards against division by zero
    ,ROUND(aov * order_count, 2)                                AS clv              -- Customer Lifetime Value
    ,RANK() OVER (ORDER BY total_revenue DESC)                  AS ranking
FROM customers_base
ORDER BY total_revenue DESC;


-- ============================================================
-- 6. GENRES — REVENUE WITH REGIONAL BREAKDOWN
-- ============================================================
-- One row per genre; columns show revenue and units sold globally
-- and broken down by region using CASE WHEN pivot
-- Note: queries 8 (simple genre summary) merged here — global
--       totals (total_revenue, total_units_sold) cover that use case

WITH genre_regions AS (
    SELECT
        g.Name                                  AS genre
        ,SUM(ii.Quantity * ii.UnitPrice)        AS total_revenue
        ,SUM(ii.Quantity)                       AS total_units_sold

        -- revenue by region
        ,SUM(CASE WHEN i.BillingCountry IN ('USA', 'Canada')
             THEN ii.Quantity * ii.UnitPrice ELSE 0 END)    AS revenue_north_america
        ,SUM(CASE WHEN i.BillingCountry IN ('Germany', 'Norway', 'Belgium', 'France', 'Ireland',
             'United Kingdom', 'Portugal', 'Netherlands', 'Spain', 'Sweden',
             'Czech Republic', 'Finland', 'Denmark', 'Italy', 'Poland', 'Austria', 'Hungary')
             THEN ii.Quantity * ii.UnitPrice ELSE 0 END)    AS revenue_europe
        ,SUM(CASE WHEN i.BillingCountry IN ('Chile', 'Brazil', 'Argentina')
             THEN ii.Quantity * ii.UnitPrice ELSE 0 END)    AS revenue_south_america
        ,SUM(CASE WHEN i.BillingCountry = 'Australia'
             THEN ii.Quantity * ii.UnitPrice ELSE 0 END)    AS revenue_australia
        ,SUM(CASE WHEN i.BillingCountry = 'India'
             THEN ii.Quantity * ii.UnitPrice ELSE 0 END)    AS revenue_asia

        -- units sold by region
        ,SUM(CASE WHEN i.BillingCountry IN ('USA', 'Canada')
             THEN ii.Quantity ELSE 0 END)                   AS units_north_america
        ,SUM(CASE WHEN i.BillingCountry IN ('Germany', 'Norway', 'Belgium', 'France', 'Ireland',
             'United Kingdom', 'Portugal', 'Netherlands', 'Spain', 'Sweden',
             'Czech Republic', 'Finland', 'Denmark', 'Italy', 'Poland', 'Austria', 'Hungary')
             THEN ii.Quantity ELSE 0 END)                   AS units_europe
        ,SUM(CASE WHEN i.BillingCountry IN ('Chile', 'Brazil', 'Argentina')
             THEN ii.Quantity ELSE 0 END)                   AS units_south_america
        ,SUM(CASE WHEN i.BillingCountry = 'Australia'
             THEN ii.Quantity ELSE 0 END)                   AS units_australia
        ,SUM(CASE WHEN i.BillingCountry = 'India'
             THEN ii.Quantity ELSE 0 END)                   AS units_asia

    FROM invoice_items ii
    JOIN tracks t   ON t.TrackId = ii.TrackId
    JOIN genres g   ON g.GenreId = t.GenreId
    JOIN invoices i ON i.InvoiceId = ii.InvoiceId
    GROUP BY g.GenreId, g.Name
)
SELECT
    genre
    ,total_revenue
    ,total_units_sold
    ,units_north_america
    ,revenue_north_america
    ,ROUND(revenue_north_america * 1.0 / total_revenue * 100, 2)    AS share_pct_north_america
    ,units_europe
    ,revenue_europe
    ,ROUND(revenue_europe        * 1.0 / total_revenue * 100, 2)    AS share_pct_europe
    ,units_south_america
    ,revenue_south_america
    ,ROUND(revenue_south_america * 1.0 / total_revenue * 100, 2)    AS share_pct_south_america
    ,units_australia
    ,revenue_australia
    ,ROUND(revenue_australia     * 1.0 / total_revenue * 100, 2)    AS share_pct_australia
    ,units_asia
    ,revenue_asia
    ,ROUND(revenue_asia          * 1.0 / total_revenue * 100, 2)    AS share_pct_asia
FROM genre_regions
ORDER BY total_revenue DESC;


-- ============================================================
-- 7. ARTISTS — REVENUE WITH REGIONAL BREAKDOWN
-- ============================================================
-- One row per artist; columns show revenue and units sold globally
-- and broken down by region using CASE WHEN pivot
-- Note: queries 10 (simple artist summary) merged here — global
--       totals (total_revenue, total_units_sold) cover that use case
-- GROUP BY ar.ArtistId, ar.Name — one row per artist

WITH artist_regions AS (
    SELECT
        ar.ArtistId
        ,ar.Name                                AS artist
        ,COUNT(DISTINCT t.TrackId)              AS tracks_in_catalog
        ,SUM(ii.Quantity * ii.UnitPrice)        AS total_revenue
        ,SUM(ii.Quantity)                       AS total_units_sold
        ,ROUND(AVG(ii.UnitPrice), 2)            AS avg_unit_price

        -- revenue by region
        ,SUM(CASE WHEN i.BillingCountry IN ('USA', 'Canada')
             THEN ii.Quantity * ii.UnitPrice ELSE 0 END)    AS revenue_north_america
        ,SUM(CASE WHEN i.BillingCountry IN ('Germany', 'Norway', 'Belgium', 'France', 'Ireland',
             'United Kingdom', 'Portugal', 'Netherlands', 'Spain', 'Sweden',
             'Czech Republic', 'Finland', 'Denmark', 'Italy', 'Poland', 'Austria', 'Hungary')
             THEN ii.Quantity * ii.UnitPrice ELSE 0 END)    AS revenue_europe
        ,SUM(CASE WHEN i.BillingCountry IN ('Chile', 'Brazil', 'Argentina')
             THEN ii.Quantity * ii.UnitPrice ELSE 0 END)    AS revenue_south_america
        ,SUM(CASE WHEN i.BillingCountry = 'Australia'
             THEN ii.Quantity * ii.UnitPrice ELSE 0 END)    AS revenue_australia
        ,SUM(CASE WHEN i.BillingCountry = 'India'
             THEN ii.Quantity * ii.UnitPrice ELSE 0 END)    AS revenue_asia

        -- units sold by region
        ,SUM(CASE WHEN i.BillingCountry IN ('USA', 'Canada')
             THEN ii.Quantity ELSE 0 END)                   AS units_north_america
        ,SUM(CASE WHEN i.BillingCountry IN ('Germany', 'Norway', 'Belgium', 'France', 'Ireland',
             'United Kingdom', 'Portugal', 'Netherlands', 'Spain', 'Sweden',
             'Czech Republic', 'Finland', 'Denmark', 'Italy', 'Poland', 'Austria', 'Hungary')
             THEN ii.Quantity ELSE 0 END)                   AS units_europe
        ,SUM(CASE WHEN i.BillingCountry IN ('Chile', 'Brazil', 'Argentina')
             THEN ii.Quantity ELSE 0 END)                   AS units_south_america
        ,SUM(CASE WHEN i.BillingCountry = 'Australia'
             THEN ii.Quantity ELSE 0 END)                   AS units_australia
        ,SUM(CASE WHEN i.BillingCountry = 'India'
             THEN ii.Quantity ELSE 0 END)                   AS units_asia

    FROM invoice_items ii
    JOIN invoices i ON i.InvoiceId = ii.InvoiceId
    JOIN tracks t   ON t.TrackId = ii.TrackId
    JOIN albums a   ON a.AlbumId = t.AlbumId
    JOIN artists ar ON ar.ArtistId = a.ArtistId
    GROUP BY ar.ArtistId, ar.Name
)
SELECT
    artist
    ,tracks_in_catalog
    ,total_revenue
    ,total_units_sold
    ,avg_unit_price
    ,units_north_america
    ,revenue_north_america
    ,ROUND(revenue_north_america * 1.0 / total_revenue * 100, 2)    AS share_pct_north_america
    ,units_europe
    ,revenue_europe
    ,ROUND(revenue_europe        * 1.0 / total_revenue * 100, 2)    AS share_pct_europe
    ,units_south_america
    ,revenue_south_america
    ,ROUND(revenue_south_america * 1.0 / total_revenue * 100, 2)    AS share_pct_south_america
    ,units_australia
    ,revenue_australia
    ,ROUND(revenue_australia     * 1.0 / total_revenue * 100, 2)    AS share_pct_australia
    ,units_asia
    ,revenue_asia
    ,ROUND(revenue_asia          * 1.0 / total_revenue * 100, 2)    AS share_pct_asia
FROM artist_regions
ORDER BY total_revenue DESC;


-- ============================================================
-- 8. ALBUMS — BEST-SELLING
-- ============================================================
-- GROUP BY on a.AlbumId, a.Title, g.Name — an album spanning
-- multiple genres will appear in multiple rows (rare in practice)

SELECT
    a.Title                             AS album
    ,ar.Name                            AS artist          -- added: artist name for context
    ,g.Name                             AS genre
    ,COUNT(DISTINCT t.TrackId)          AS track_count
    ,SUM(ii.Quantity)                   AS units_sold
    ,ROUND(SUM(ii.Quantity * ii.UnitPrice), 2)  AS revenue
FROM albums a
JOIN artists ar     ON ar.ArtistId = a.ArtistId    -- added join to get artist name
JOIN tracks t       ON a.AlbumId = t.AlbumId
JOIN invoice_items ii ON t.TrackId = ii.TrackId
JOIN genres g       ON g.GenreId = t.GenreId
GROUP BY a.AlbumId, a.Title, ar.Name, g.Name
ORDER BY revenue DESC;


-- ============================================================
-- 9. TRACKS — BEST-SELLING
-- ============================================================
-- MAX(UnitPrice) instead of bare UnitPrice — safe aggregation
-- for stricter SQL engines beyond SQLite

SELECT
    t.TrackId
    ,t.Name                                     AS track
    ,ar.Name                                    AS artist      -- added: artist name for context
    ,g.Name                                     AS genre
    ,MAX(ii.UnitPrice)                          AS unit_price
    ,SUM(ii.Quantity)                           AS units_sold
    ,ROUND(SUM(ii.Quantity * ii.UnitPrice), 2)  AS revenue
FROM tracks t
JOIN invoice_items ii ON t.TrackId = ii.TrackId
JOIN genres g         ON g.GenreId = t.GenreId
JOIN albums a         ON a.AlbumId = t.AlbumId     -- added join to get artist name
JOIN artists ar       ON ar.ArtistId = a.ArtistId
GROUP BY t.TrackId, t.Name, g.Name, ar.Name
ORDER BY units_sold DESC, t.TrackId;


-- ============================================================
-- 10. MEDIA — MEDIA TYPE REVENUE BY COUNTRY (PIVOT)
-- ============================================================
-- PIVOT simulated via CASE WHEN — SQLite has no native PIVOT
-- Each media type becomes a separate revenue column

SELECT
    i.BillingCountry                                                                AS country
    ,SUM(CASE WHEN mt.Name = 'MPEG audio file'
         THEN ii.Quantity * ii.UnitPrice ELSE 0 END)                                AS revenue_mpeg
    ,SUM(CASE WHEN mt.Name = 'Protected AAC audio file'
         THEN ii.Quantity * ii.UnitPrice ELSE 0 END)                                AS revenue_aac_protected
    ,SUM(CASE WHEN mt.Name = 'Protected MPEG-4 video file'
         THEN ii.Quantity * ii.UnitPrice ELSE 0 END)                                AS revenue_mpeg4_video
    ,SUM(CASE WHEN mt.Name = 'Purchased AAC audio file'
         THEN ii.Quantity * ii.UnitPrice ELSE 0 END)                                AS revenue_aac_purchased
    ,SUM(CASE WHEN mt.Name = 'AAC audio file'
         THEN ii.Quantity * ii.UnitPrice ELSE 0 END)                                AS revenue_aac
    ,ROUND(SUM(ii.Quantity * ii.UnitPrice), 2)                                      AS revenue_total
FROM media_types mt
JOIN tracks t           ON mt.MediaTypeId = t.MediaTypeId
JOIN invoice_items ii   ON t.TrackId = ii.TrackId
JOIN invoices i         ON i.InvoiceId = ii.InvoiceId
GROUP BY i.BillingCountry
ORDER BY revenue_total DESC;
