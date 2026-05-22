-- =============================================================================
-- 03_file_format_and_stage.sql
-- Purpose:  Create the CSV file format and external stage pointing to S3.
-- Run as:   ACCOUNTADMIN (or a role with USAGE on the storage integration).
-- Order:    Run THIRD, after storage integration is created and AWS trust
--           policy is configured.
-- =============================================================================

USE ROLE ACCOUNTADMIN;
USE WAREHOUSE PRODUCT_WH;

-- CSV file format for product data
CREATE FILE FORMAT IF NOT EXISTS AWS_PIPELINE_DB.STAGING.CSV_FORMAT
    TYPE                         = 'CSV'
    FIELD_DELIMITER              = ','
    RECORD_DELIMITER             = '\n'
    SKIP_HEADER                  = 1
    TRIM_SPACE                   = TRUE
    FIELD_OPTIONALLY_ENCLOSED_BY = '"'
    NULL_IF                      = ('NULL', 'null', '')
    ERROR_ON_COLUMN_COUNT_MISMATCH = FALSE
    REPLACE_INVALID_CHARACTERS   = TRUE
    EMPTY_FIELD_AS_NULL          = TRUE
    SKIP_BYTE_ORDER_MARK         = TRUE
    ENCODING                     = 'WINDOWS1252'
    MULTI_LINE                   = TRUE
    ESCAPE                       = 'NONE'
    ESCAPE_UNENCLOSED_FIELD      = '\\';

-- External stage pointing to S3 bucket prefix
CREATE STAGE IF NOT EXISTS AWS_PIPELINE_DB.STAGING.S3_SALES_STAGE
    STORAGE_INTEGRATION = S3_PRODUCT_INT
    URL                 = 's3://ashritha-snowflake-products-us-east-2-2026/raw/products/'
    FILE_FORMAT         = (FORMAT_NAME = AWS_PIPELINE_DB.STAGING.CSV_FORMAT)
    COMMENT             = 'External stage for product CSV ingestion from S3';

-- Verify the stage can list files
LIST @AWS_PIPELINE_DB.STAGING.S3_SALES_STAGE;
