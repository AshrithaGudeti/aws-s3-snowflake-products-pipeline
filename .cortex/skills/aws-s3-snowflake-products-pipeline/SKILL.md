---
name: aws-s3-snowflake-products-pipeline
description: Use when working with the AWS S3 to Snowflake products data pipeline — ingestion, staging, curation, task automation, validation, or troubleshooting for the AWS_PIPELINE_DB project.
---

# AWS S3 to Snowflake Products Pipeline Skill

## Overview
This skill covers the AWS S3 to Snowflake products data pipeline built in `AWS_PIPELINE_DB`. Use it for any questions about the pipeline architecture, objects, troubleshooting, or modifications.

## Pipeline Objects

| Object | Fully Qualified Name | Type |
|---|---|---|
| Database | `AWS_PIPELINE_DB` | DATABASE |
| Staging Schema | `AWS_PIPELINE_DB.STAGING` | SCHEMA |
| Curated Schema | `AWS_PIPELINE_DB.CURATED` | SCHEMA |
| Warehouse | `PRODUCT_WH` | WAREHOUSE (X-Small) |
| Storage Integration | `S3_PRODUCT_INT` | STORAGE INTEGRATION |
| File Format | `AWS_PIPELINE_DB.STAGING.CSV_FORMAT` | FILE FORMAT (CSV) |
| External Stage | `AWS_PIPELINE_DB.STAGING.S3_SALES_STAGE` | EXTERNAL STAGE |
| Raw Table | `AWS_PIPELINE_DB.STAGING.PRODUCTS_RAW` | TABLE (13 columns) |
| Curated Table | `AWS_PIPELINE_DB.CURATED.PRODUCTS_CURATED` | TABLE (16 columns) |
| Load Task | `AWS_PIPELINE_DB.STAGING.LOAD_PRODUCTS_RAW_TASK` | TASK (daily 8 AM CT) |
| Refresh Task | `AWS_PIPELINE_DB.CURATED.REFRESH_PRODUCTS_CURATED_TASK` | TASK (daily 9 AM CT) |

## Data Flow
1. CSV files land in S3 bucket `ashritha-snowflake-products-us-east-2-2026/raw/products/`
2. `S3_PRODUCT_INT` provides IAM role-based access (no keys stored in Snowflake)
3. `S3_SALES_STAGE` external stage points to the S3 prefix
4. `LOAD_PRODUCTS_RAW_TASK` runs COPY INTO daily at 8 AM CT → `PRODUCTS_RAW`
5. `REFRESH_PRODUCTS_CURATED_TASK` runs CTAS daily at 9 AM CT → `PRODUCTS_CURATED`

## Curated Table Transformations
- TRIM() on all string columns
- `DISCOUNT_AMOUNT` = MRP - SELLPRICE
- `DISCOUNT_PERCENT_CALC` = ((MRP - SELLPRICE) / NULLIF(MRP, 0)) * 100
- `PRICE_SEGMENT`: Budget (< 500), Mid-Range (500-1500), Premium (> 1500)
- Filter: WHERE PRODUCT_ID IS NOT NULL

## Common Operations

### Resume/Suspend Tasks
```sql
ALTER TASK AWS_PIPELINE_DB.STAGING.LOAD_PRODUCTS_RAW_TASK RESUME;
ALTER TASK AWS_PIPELINE_DB.CURATED.REFRESH_PRODUCTS_CURATED_TASK RESUME;
```

### Check Task History
```sql
SELECT * FROM TABLE(INFORMATION_SCHEMA.TASK_HISTORY(
    TASK_NAME => 'LOAD_PRODUCTS_RAW_TASK',
    SCHEDULED_TIME_RANGE_START => DATEADD(DAY, -1, CURRENT_TIMESTAMP())
));
```

### Force Reload Files
Add `FORCE = TRUE` to the COPY INTO statement to reload previously loaded files.

### Validate Data
Run the queries in `sql/09_validation_queries.sql` for row counts, distributions, and freshness checks.

## SQL File Execution Order
1. `sql/01_database_schema_setup.sql`
2. `sql/02_storage_integration.sql`
3. `sql/03_file_format_and_stage.sql`
4. `sql/04_raw_table.sql`
5. `sql/05_raw_load.sql`
6. `sql/06_curated_table_definition.sql`
7. `sql/07_build_products_curated.sql`
8. `sql/08_tasks.sql`
9. `sql/09_validation_queries.sql`

## Troubleshooting
- **0 rows loaded:** Check `LIST @AWS_PIPELINE_DB.STAGING.S3_SALES_STAGE;` — files may already be loaded (use FORCE=TRUE to reload)
- **Integration errors:** Run `DESCRIBE INTEGRATION S3_PRODUCT_INT;` and verify ARN/external ID in IAM trust policy
- **Task not running:** Tasks are created SUSPENDED — run `ALTER TASK ... RESUME`
- **Parse errors:** Check `SELECT * FROM TABLE(VALIDATE(PRODUCTS_RAW, JOB_ID => '_last'));`
