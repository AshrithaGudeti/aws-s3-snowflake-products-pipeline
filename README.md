# AWS S3 to Snowflake Products Pipeline

## Project Overview

An automated data pipeline that ingests product CSV data from an AWS S3 bucket into Snowflake, transforms it through a staging-to-curated layer architecture, and maintains freshness via scheduled Snowflake tasks.

**Key facts:**
- **Source:** CSV files in AWS S3 (`s3://ashritha-snowflake-products-us-east-2-2026/raw/products/`)
- **Snowflake database:** `AWS_PIPELINE_DB`
- **Schemas:** `STAGING` (raw ingestion) and `CURATED` (cleaned + enriched)
- **Warehouse:** `PRODUCT_WH` (X-Small, auto-suspend 60s)
- **Automation:** Two Snowflake tasks on cron schedules
- **No Python required** — entire pipeline is pure SQL

---

## Architecture

```
┌──────────────┐     ┌─────────────────────┐     ┌──────────────────────┐
│  AWS S3      │────▶│  Storage Integration │────▶│  External Stage      │
│  CSV files   │     │  S3_PRODUCT_INT      │     │  S3_SALES_STAGE      │
└──────────────┘     └─────────────────────┘     └──────────┬───────────┘
                                                            │
                                                            ▼
                                                 ┌──────────────────────┐
                                                 │  STAGING.PRODUCTS_RAW│
                                                 │  (COPY INTO via task)│
                                                 └──────────┬───────────┘
                                                            │
                                                            ▼
                                                 ┌──────────────────────┐
                                                 │  CURATED.PRODUCTS_   │
                                                 │  CURATED (CTAS task) │
                                                 └──────────────────────┘
```

See [docs/architecture.md](docs/architecture.md) for a detailed flow description.

---

## AWS Side Setup Summary

1. **S3 Bucket:** `ashritha-snowflake-products-us-east-2-2026` in `us-east-2`
   - CSV files placed under the `raw/products/` prefix
2. **IAM Role:** `snowflake-s3-product-role` (`arn:aws:iam::102700623274:role/snowflake-s3-product-role`)
   - Trust policy allows Snowflake's IAM user (`arn:aws:iam::212925874020:user/s2vl1000-s`) to assume this role
   - External ID: `WH89549_SFCRole=5_DoM3RX4jklyaQNQzPpOnrLNltsc=`
3. **IAM Policy:** Grants `s3:GetObject`, `s3:GetObjectVersion`, `s3:ListBucket` on the bucket/prefix

---

## Snowflake Side Setup Summary

| Object | Type | Schema | Purpose |
|---|---|---|---|
| `AWS_PIPELINE_DB` | Database | — | Project database |
| `STAGING` | Schema | — | Raw ingestion layer |
| `CURATED` | Schema | — | Cleaned and enriched layer |
| `PRODUCT_WH` | Warehouse | — | X-Small compute for all operations |
| `S3_PRODUCT_INT` | Storage Integration | — | S3 access via IAM role |
| `CSV_FORMAT` | File Format | STAGING | CSV parsing config |
| `S3_SALES_STAGE` | External Stage | STAGING | Points to S3 bucket prefix |
| `PRODUCTS_RAW` | Table | STAGING | Raw product data with metadata columns |
| `PRODUCTS_CURATED` | Table | CURATED | Trimmed, enriched product data |
| `LOAD_PRODUCTS_RAW_TASK` | Task | STAGING | Scheduled COPY INTO (daily 8 AM CT) |
| `REFRESH_PRODUCTS_CURATED_TASK` | Task | CURATED | Scheduled CTAS refresh (daily 9 AM CT) |

---

## Execution Order of SQL Files

Run these scripts **in order** when setting up from scratch:

| # | File | Description |
|---|---|---|
| 1 | `sql/01_database_schema_setup.sql` | Creates database, schemas, and warehouse |
| 2 | `sql/02_storage_integration.sql` | Creates storage integration (requires ACCOUNTADMIN) |
| 3 | `sql/03_file_format_and_stage.sql` | Creates CSV file format and external stage |
| 4 | `sql/04_raw_table.sql` | Creates PRODUCTS_RAW staging table |
| 5 | `sql/05_raw_load.sql` | One-time COPY INTO to load raw data |
| 6 | `sql/06_curated_table_definition.sql` | Documents PRODUCTS_CURATED table DDL |
| 7 | `sql/07_build_products_curated.sql` | CTAS to build curated table from raw |
| 8 | `sql/08_tasks.sql` | Creates both scheduled tasks |
| 9 | `sql/09_validation_queries.sql` | Validation and sanity-check queries |

---

## Task Automation Summary

### LOAD_PRODUCTS_RAW_TASK
- **Schedule:** Daily at 8:00 AM America/Chicago
- **Action:** `COPY INTO STAGING.PRODUCTS_RAW` from `@S3_SALES_STAGE`
- **Warehouse:** `PRODUCT_WH`
- **Error handling:** `ON_ERROR = 'CONTINUE'`
- **State:** Suspended by default resume with `ALTER TASK ... RESUME` when ready

### REFRESH_PRODUCTS_CURATED_TASK
- **Schedule:** Daily at 9:00 AM America/Chicago (1 hour after raw load)
- **Action:** `CREATE OR REPLACE TABLE CURATED.PRODUCTS_CURATED AS SELECT ...` from raw
- **Warehouse:** `PRODUCT_WH`
- **State:** Suspended by default resume with `ALTER TASK ... RESUME` when ready

**To activate tasks:**
```sql
ALTER TASK AWS_PIPELINE_DB.STAGING.LOAD_PRODUCTS_RAW_TASK RESUME;
ALTER TASK AWS_PIPELINE_DB.CURATED.REFRESH_PRODUCTS_CURATED_TASK RESUME;
```

**To suspend tasks:**
```sql
ALTER TASK AWS_PIPELINE_DB.STAGING.LOAD_PRODUCTS_RAW_TASK SUSPEND;
ALTER TASK AWS_PIPELINE_DB.CURATED.REFRESH_PRODUCTS_CURATED_TASK SUSPEND;
```

---

## Troubleshooting

### Common Issues

**1. COPY INTO loads 0 rows**
- Verify files exist at the S3 prefix: `LIST @AWS_PIPELINE_DB.STAGING.S3_SALES_STAGE;`
- Check if files were already loaded (Snowflake skips previously loaded files by default)
- Force reload: add `FORCE = TRUE` to COPY INTO statement

**2. Storage integration errors**
- Confirm the IAM role trust policy includes the correct Snowflake IAM user ARN and external ID
- Run: `DESCRIBE INTEGRATION S3_PRODUCT_INT;` to verify ARN and external ID values

**3. Task not running**
- Check task state: `SHOW TASKS IN AWS_PIPELINE_DB.STAGING;`
- Tasks are created in SUSPENDED state you must explicitly RESUME them
- Verify warehouse exists and is not dropped

**4. File format parse errors**
- The CSV_FORMAT uses `ERROR_ON_COLUMN_COUNT_MISMATCH = FALSE` and `ON_ERROR = 'CONTINUE'`
- Check for parse issues: `SELECT * FROM TABLE(VALIDATE(PRODUCTS_RAW, JOB_ID => '_last'));`

**5. Curated table missing expected columns**
- PRODUCTS_CURATED is a full CTAS rebuild it will reflect the latest transformation logic
- Computed columns: `DISCOUNT_AMOUNT`, `DISCOUNT_PERCENT_CALC`, `PRICE_SEGMENT`

### Monitoring Queries
```sql
-- Check task execution history
SELECT *
FROM TABLE(INFORMATION_SCHEMA.TASK_HISTORY(
    TASK_NAME => 'LOAD_PRODUCTS_RAW_TASK',
    SCHEDULED_TIME_RANGE_START => DATEADD(DAY, -1, CURRENT_TIMESTAMP())
));

-- Check COPY INTO load history
SELECT * FROM AWS_PIPELINE_DB.INFORMATION_SCHEMA.LOAD_HISTORY
WHERE TABLE_NAME = 'PRODUCTS_RAW'
ORDER BY LAST_LOAD_TIME DESC
LIMIT 10;
```

---

## How to Push to Git

```bash
# 1. Initialize a Git repository (if not already done)
cd aws-s3-snowflake-products-pipeline
git init

# 2. Add all files
git add .

# 3. Commit
git commit -m "Initial commit: AWS S3 to Snowflake products pipeline"

# 4. Add your remote (replace with your repo URL)
git remote add origin https://github.com/<your-org>/aws-s3-snowflake-products-pipeline.git

# 5. Push
git push -u origin main
```

> **Security reminder:** Never commit AWS keys, Snowflake passwords, or other secrets. The `.gitignore` file is configured to exclude `.env` files and other sensitive items. See `config/environment_notes.md` for guidance on what values are environment-specific.

---
