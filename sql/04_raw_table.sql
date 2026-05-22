-- =============================================================================
-- 04_raw_table.sql
-- Purpose:  Create the PRODUCTS_RAW staging table.
-- Run as:   ACCOUNTADMIN or table owner role.
-- Order:    Run FOURTH, after stage is created.
-- Notes:    _LOADED_AT and _SOURCE_FILE are audit/metadata columns populated
--           during the COPY INTO operation.
-- =============================================================================

USE ROLE ACCOUNTADMIN;
USE WAREHOUSE PRODUCT_WH;

CREATE TABLE IF NOT EXISTS AWS_PIPELINE_DB.STAGING.PRODUCTS_RAW (
    S_NO          NUMBER(38,0),
    BRAND_NAME    VARCHAR(16777216),
    PRODUCT_ID    VARCHAR(16777216),
    PRODUCT_NAME  VARCHAR(16777216),
    BRAND_DESC    VARCHAR(16777216),
    PRODUCT_SIZE  VARCHAR(16777216),
    CURRENCY      VARCHAR(16777216),
    MRP           NUMBER(10,2),
    SELLPRICE     NUMBER(10,2),
    DISCOUNT      VARCHAR(16777216),
    CATEGORY      VARCHAR(16777216),
    _LOADED_AT    TIMESTAMP_NTZ(9),
    _SOURCE_FILE  VARCHAR(16777216)
);
