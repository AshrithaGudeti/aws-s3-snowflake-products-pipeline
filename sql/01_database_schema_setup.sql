-- =============================================================================
-- 01_database_schema_setup.sql
-- Purpose:  Create the project database, schemas, and warehouse.
-- Run as:   ACCOUNTADMIN (or a role with CREATE DATABASE/WAREHOUSE privileges)
-- Order:    Run FIRST before all other scripts.
-- =============================================================================

USE ROLE ACCOUNTADMIN;

-- Create the project database
CREATE DATABASE IF NOT EXISTS AWS_PIPELINE_DB;

-- Create schemas
CREATE SCHEMA IF NOT EXISTS AWS_PIPELINE_DB.STAGING;
CREATE SCHEMA IF NOT EXISTS AWS_PIPELINE_DB.CURATED;

-- Create the warehouse
CREATE WAREHOUSE IF NOT EXISTS PRODUCT_WH
    WAREHOUSE_SIZE = 'X-SMALL'
    AUTO_SUSPEND   = 60
    AUTO_RESUME    = TRUE
    INITIALLY_SUSPENDED = TRUE;
