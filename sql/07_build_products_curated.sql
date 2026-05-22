-- =============================================================================
-- 07_build_products_curated.sql
-- Purpose:  Build (or rebuild) the curated products table from the raw staging
--           table. This is the same logic used by the scheduled task.
-- Run as:   ACCOUNTADMIN or role with CREATE TABLE on CURATED schema.
-- Order:    Run SEVENTH, after raw data is loaded.
-- Notes:    - CREATE OR REPLACE does a full rebuild each time
--           - TRIM() removes leading/trailing whitespace from string columns
--           - DISCOUNT_AMOUNT = MRP - SELLPRICE
--           - DISCOUNT_PERCENT_CALC avoids division by zero via NULLIF
--           - PRICE_SEGMENT categorizes by sell price tier
--           - Rows with NULL PRODUCT_ID are excluded
-- =============================================================================

USE ROLE ACCOUNTADMIN;
USE WAREHOUSE PRODUCT_WH;

CREATE OR REPLACE TABLE AWS_PIPELINE_DB.CURATED.PRODUCTS_CURATED AS
SELECT
    S_NO,
    TRIM(BRAND_NAME)    AS BRAND_NAME,
    TRIM(PRODUCT_ID)    AS PRODUCT_ID,
    TRIM(PRODUCT_NAME)  AS PRODUCT_NAME,
    TRIM(BRAND_DESC)    AS BRAND_DESC,
    TRIM(PRODUCT_SIZE)  AS PRODUCT_SIZE,
    TRIM(CURRENCY)      AS CURRENCY,
    MRP,
    SELLPRICE,
    TRIM(DISCOUNT)      AS DISCOUNT,
    TRIM(CATEGORY)      AS CATEGORY,
    (MRP - SELLPRICE)   AS DISCOUNT_AMOUNT,
    ROUND(((MRP - SELLPRICE) / NULLIF(MRP, 0)) * 100, 2) AS DISCOUNT_PERCENT_CALC,
    CASE
        WHEN SELLPRICE < 500              THEN 'Budget'
        WHEN SELLPRICE BETWEEN 500 AND 1500 THEN 'Mid-Range'
        ELSE 'Premium'
    END AS PRICE_SEGMENT,
    _LOADED_AT,
    _SOURCE_FILE
FROM AWS_PIPELINE_DB.STAGING.PRODUCTS_RAW
WHERE PRODUCT_ID IS NOT NULL;
