-- =============================================================================
-- 08_tasks.sql
-- Purpose:  Create the two scheduled Snowflake tasks for automated pipeline
--           execution. Tasks are created SUSPENDED — resume them when ready.
-- Run as:   ACCOUNTADMIN (or role with CREATE TASK + EXECUTE TASK privileges).
-- Order:    Run EIGHTH, after all tables and stages are in place.
-- =============================================================================

USE ROLE ACCOUNTADMIN;

-- ---------------------------------------------------------------------------
-- Task 1: Load raw data from S3 into STAGING.PRODUCTS_RAW
-- Schedule: Daily at 8:00 AM America/Chicago
-- ---------------------------------------------------------------------------
CREATE OR REPLACE TASK AWS_PIPELINE_DB.STAGING.LOAD_PRODUCTS_RAW_TASK
    WAREHOUSE = PRODUCT_WH
    SCHEDULE  = 'USING CRON 0 8 * * * America/Chicago'
AS
COPY INTO AWS_PIPELINE_DB.STAGING.PRODUCTS_RAW (
    S_NO,
    BRAND_NAME,
    PRODUCT_ID,
    PRODUCT_NAME,
    BRAND_DESC,
    PRODUCT_SIZE,
    CURRENCY,
    MRP,
    SELLPRICE,
    DISCOUNT,
    CATEGORY,
    _LOADED_AT,
    _SOURCE_FILE
)
FROM (
    SELECT
        TRY_TO_NUMBER($1),
        $2,
        $3,
        $4,
        $5,
        $6,
        $7,
        TRY_TO_NUMBER($8),
        TRY_TO_NUMBER($9),
        $10,
        $11,
        CURRENT_TIMESTAMP(),
        METADATA$FILENAME
    FROM @AWS_PIPELINE_DB.STAGING.S3_SALES_STAGE
)
FILE_FORMAT = (FORMAT_NAME = AWS_PIPELINE_DB.STAGING.CSV_FORMAT)
ON_ERROR = 'CONTINUE';

-- ---------------------------------------------------------------------------
-- Task 2: Rebuild CURATED.PRODUCTS_CURATED from raw data
-- Schedule: Daily at 9:00 AM America/Chicago (1 hour after raw load)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE TASK AWS_PIPELINE_DB.CURATED.REFRESH_PRODUCTS_CURATED_TASK
    WAREHOUSE = PRODUCT_WH
    SCHEDULE  = 'USING CRON 0 9 * * * America/Chicago'
AS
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
    (MRP - SELLPRICE) AS DISCOUNT_AMOUNT,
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

-- ---------------------------------------------------------------------------
-- Resume tasks when ready (uncomment to activate)
-- ---------------------------------------------------------------------------
-- ALTER TASK AWS_PIPELINE_DB.STAGING.LOAD_PRODUCTS_RAW_TASK RESUME;
-- ALTER TASK AWS_PIPELINE_DB.CURATED.REFRESH_PRODUCTS_CURATED_TASK RESUME;

-- ---------------------------------------------------------------------------
-- Verify task creation
-- ---------------------------------------------------------------------------
SHOW TASKS IN AWS_PIPELINE_DB.STAGING;
SHOW TASKS IN AWS_PIPELINE_DB.CURATED;
