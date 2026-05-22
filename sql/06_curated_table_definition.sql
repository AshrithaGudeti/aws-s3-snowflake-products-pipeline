-- =============================================================================
-- 06_curated_table_definition.sql
-- Purpose:  Documents the PRODUCTS_CURATED table DDL. This table is created
--           via CTAS (see 07_build_products_curated.sql), so this DDL serves
--           as a reference for the final schema.
-- Order:    Run SIXTH if you want to pre-create the table structure. Otherwise,
--           07_build_products_curated.sql will create it via CTAS.
-- =============================================================================

USE ROLE ACCOUNTADMIN;
USE WAREHOUSE PRODUCT_WH;

CREATE TABLE IF NOT EXISTS AWS_PIPELINE_DB.CURATED.PRODUCTS_CURATED (
    S_NO                   NUMBER(38,0),
    BRAND_NAME             VARCHAR(16777216),
    PRODUCT_ID             VARCHAR(16777216),
    PRODUCT_NAME           VARCHAR(16777216),
    BRAND_DESC             VARCHAR(16777216),
    PRODUCT_SIZE           VARCHAR(16777216),
    CURRENCY               VARCHAR(16777216),
    MRP                    NUMBER(10,2),
    SELLPRICE              NUMBER(10,2),
    DISCOUNT               VARCHAR(16777216),
    CATEGORY               VARCHAR(16777216),
    DISCOUNT_AMOUNT        NUMBER(11,2),
    DISCOUNT_PERCENT_CALC  NUMBER(23,2),
    PRICE_SEGMENT          VARCHAR(9),
    _LOADED_AT             TIMESTAMP_NTZ(9),
    _SOURCE_FILE           VARCHAR(16777216)
);
