-- =============================================================================
-- 09_validation_queries.sql
-- Purpose:  Validation and sanity-check queries to verify pipeline health.
-- Run as:   Any role with SELECT on the tables.
-- Order:    Run LAST, after all other scripts have been executed.
-- =============================================================================

USE ROLE ACCOUNTADMIN;
USE WAREHOUSE PRODUCT_WH;

-- ---------------------------------------------------------------------------
-- 1. Raw row count check
-- ---------------------------------------------------------------------------
SELECT 'STAGING.PRODUCTS_RAW' AS TABLE_NAME, COUNT(*) AS ROW_COUNT
FROM AWS_PIPELINE_DB.STAGING.PRODUCTS_RAW;

-- ---------------------------------------------------------------------------
-- 2. Curated row count check
-- ---------------------------------------------------------------------------
SELECT 'CURATED.PRODUCTS_CURATED' AS TABLE_NAME, COUNT(*) AS ROW_COUNT
FROM AWS_PIPELINE_DB.CURATED.PRODUCTS_CURATED;

-- ---------------------------------------------------------------------------
-- 3. Row count comparison (raw vs curated — difference = filtered NULL PRODUCT_IDs)
-- ---------------------------------------------------------------------------
SELECT
    (SELECT COUNT(*) FROM AWS_PIPELINE_DB.STAGING.PRODUCTS_RAW)    AS RAW_COUNT,
    (SELECT COUNT(*) FROM AWS_PIPELINE_DB.CURATED.PRODUCTS_CURATED) AS CURATED_COUNT,
    (SELECT COUNT(*) FROM AWS_PIPELINE_DB.STAGING.PRODUCTS_RAW)
      - (SELECT COUNT(*) FROM AWS_PIPELINE_DB.CURATED.PRODUCTS_CURATED) AS FILTERED_ROWS;

-- ---------------------------------------------------------------------------
-- 4. Sample preview — raw table (first 10 rows)
-- ---------------------------------------------------------------------------
SELECT *
FROM AWS_PIPELINE_DB.STAGING.PRODUCTS_RAW
LIMIT 10;

-- ---------------------------------------------------------------------------
-- 5. Sample preview — curated table (first 10 rows)
-- ---------------------------------------------------------------------------
SELECT *
FROM AWS_PIPELINE_DB.CURATED.PRODUCTS_CURATED
LIMIT 10;

-- ---------------------------------------------------------------------------
-- 6. Category distribution
-- ---------------------------------------------------------------------------
SELECT
    CATEGORY,
    COUNT(*)       AS PRODUCT_COUNT,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS PERCENTAGE
FROM AWS_PIPELINE_DB.CURATED.PRODUCTS_CURATED
GROUP BY CATEGORY
ORDER BY PRODUCT_COUNT DESC;

-- ---------------------------------------------------------------------------
-- 7. Average sell price by brand
-- ---------------------------------------------------------------------------
SELECT
    BRAND_NAME,
    COUNT(*)                   AS PRODUCT_COUNT,
    ROUND(AVG(SELLPRICE), 2)   AS AVG_SELL_PRICE,
    ROUND(MIN(SELLPRICE), 2)   AS MIN_SELL_PRICE,
    ROUND(MAX(SELLPRICE), 2)   AS MAX_SELL_PRICE
FROM AWS_PIPELINE_DB.CURATED.PRODUCTS_CURATED
GROUP BY BRAND_NAME
ORDER BY AVG_SELL_PRICE DESC;

-- ---------------------------------------------------------------------------
-- 8. Price segment distribution
-- ---------------------------------------------------------------------------
SELECT
    PRICE_SEGMENT,
    COUNT(*)       AS PRODUCT_COUNT,
    ROUND(AVG(SELLPRICE), 2) AS AVG_SELL_PRICE
FROM AWS_PIPELINE_DB.CURATED.PRODUCTS_CURATED
GROUP BY PRICE_SEGMENT
ORDER BY AVG_SELL_PRICE;

-- ---------------------------------------------------------------------------
-- 9. Check for NULL PRODUCT_IDs in raw (these are filtered in curated)
-- ---------------------------------------------------------------------------
SELECT COUNT(*) AS NULL_PRODUCT_ID_COUNT
FROM AWS_PIPELINE_DB.STAGING.PRODUCTS_RAW
WHERE PRODUCT_ID IS NULL;

-- ---------------------------------------------------------------------------
-- 10. Latest load timestamp (data freshness check)
-- ---------------------------------------------------------------------------
SELECT
    MAX(_LOADED_AT) AS LATEST_LOAD,
    MIN(_LOADED_AT) AS EARLIEST_LOAD,
    COUNT(DISTINCT _SOURCE_FILE) AS FILES_LOADED
FROM AWS_PIPELINE_DB.STAGING.PRODUCTS_RAW;
