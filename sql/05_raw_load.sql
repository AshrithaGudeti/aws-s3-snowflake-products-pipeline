-- =============================================================================
-- 05_raw_load.sql
-- Purpose:  One-time (or ad-hoc) COPY INTO to load data from S3 into the raw
--           staging table. This is the same logic used by the scheduled task.
-- Run as:   ACCOUNTADMIN or role with INSERT on PRODUCTS_RAW.
-- Order:    Run FIFTH, for initial data load. After this, the task handles
--           ongoing loads automatically.
-- Notes:    - TRY_TO_NUMBER() safely casts numeric fields (returns NULL on failure)
--           - CURRENT_TIMESTAMP() and METADATA$FILENAME add audit metadata
--           - ON_ERROR = 'CONTINUE' skips bad rows instead of aborting
--           - Snowflake tracks loaded files; re-running skips already-loaded files
--             unless FORCE = TRUE is added
-- =============================================================================

USE ROLE ACCOUNTADMIN;
USE WAREHOUSE PRODUCT_WH;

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
