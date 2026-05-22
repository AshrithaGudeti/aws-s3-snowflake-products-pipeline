-- =============================================================================
-- 02_storage_integration.sql
-- Purpose:  Create the storage integration for secure S3 access.
-- Run as:   ACCOUNTADMIN (storage integrations require ACCOUNTADMIN).
-- Order:    Run SECOND, after database/schema setup.
--
-- IMPORTANT: After creating this integration, run:
--     DESCRIBE INTEGRATION S3_PRODUCT_INT;
--   to retrieve STORAGE_AWS_IAM_USER_ARN and STORAGE_AWS_EXTERNAL_ID.
--   Configure these in your AWS IAM role trust policy.
-- =============================================================================

USE ROLE ACCOUNTADMIN;

CREATE STORAGE INTEGRATION IF NOT EXISTS S3_PRODUCT_INT
    TYPE                      = EXTERNAL_STAGE
    STORAGE_PROVIDER          = 'S3'
    ENABLED                   = TRUE
    STORAGE_AWS_ROLE_ARN      = 'arn:aws:iam::<YOUR_AWS_ACCOUNT_ID>:role/snowflake-s3-product-role'  -- PLACEHOLDER: replace with your AWS account ID
    STORAGE_ALLOWED_LOCATIONS = ('s3://ashritha-snowflake-products-us-east-2-2026/raw/products/');

-- After creation, retrieve these values for the IAM trust policy:
DESCRIBE INTEGRATION S3_PRODUCT_INT;
-- Look for: STORAGE_AWS_IAM_USER_ARN and STORAGE_AWS_EXTERNAL_ID
