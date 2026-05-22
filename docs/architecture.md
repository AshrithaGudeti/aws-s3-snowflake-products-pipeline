# Architecture: AWS S3 to Snowflake Products Pipeline

## End-to-End Data Flow

```
┌───────────────────────────────────────────────────────────────────────────────┐
│                              AWS SIDE                                        │
│                                                                              │
│  ┌─────────────────────────────────────────────────────────────────┐         │
│  │  S3 Bucket: ashritha-snowflake-products-us-east-2-2026           │         │
│  │  Prefix:    raw/products/                                       │         │
│  │  Region:    us-east-2                                           │         │
│  │  Contents:  Product CSV files                                   │         │
│  └──────────────────────────────┬──────────────────────────────────┘         │
│                                 │                                            │
│  ┌──────────────────────────────▼──────────────────────────────────┐         │
│  │  IAM Role: snowflake-s3-product-role                            │         │
│  │  Trust:    Snowflake IAM user (cross-account AssumeRole)        │         │
│  └──────────────────────────────┬──────────────────────────────────┘         │
│                                 │                                            │
└─────────────────────────────────┼────────────────────────────────────────────┘
                                  │
                                  ▼
┌───────────────────────────────────────────────────────────────────────────────┐
│                           SNOWFLAKE SIDE                                     │
│                                                                              │
│  ┌──────────────────────────────────────────────────────────────────┐        │
│  │  Storage Integration: S3_PRODUCT_INT                             │        │
│  │  - TYPE = EXTERNAL_STAGE                                         │        │
│  │  - STORAGE_PROVIDER = 'S3'                                       │        │
│  │  - STORAGE_AWS_ROLE_ARN = '<IAM Role ARN>'                       │        │
│  │  - STORAGE_ALLOWED_LOCATIONS = ('s3://.../')                     │        │
│  │  - Generates Snowflake IAM user ARN + external ID for trust      │        │
│  └──────────────────────────────┬───────────────────────────────────┘        │
│                                 │                                            │
│                                 ▼                                            │
│  ┌──────────────────────────────────────────────────────────────────┐        │
│  │  External Stage: AWS_PIPELINE_DB.STAGING.S3_SALES_STAGE          │        │
│  │  - URL = 's3://ashritha-snowflake-products-us-east-2-2026/        │        │
│  │           raw/products/'                                         │        │
│  │  - STORAGE_INTEGRATION = S3_PRODUCT_INT                          │        │
│  │  - FILE_FORMAT = CSV_FORMAT                                      │        │
│  └──────────────────────────────┬───────────────────────────────────┘        │
│                                 │                                            │
│                    ┌────────────▼────────────┐                               │
│                    │   CSV_FORMAT             │                               │
│                    │   SKIP_HEADER=1          │                               │
│                    │   FIELD_DELIMITER=','    │                               │
│                    │   TRIM_SPACE=TRUE        │                               │
│                    │   ERROR_ON_COLUMN_       │                               │
│                    │   COUNT_MISMATCH=FALSE   │                               │
│                    └────────────┬────────────┘                               │
│                                 │                                            │
│                                 ▼                                            │
│  ┌──────────────────────────────────────────────────────────────────┐        │
│  │  STAGING.PRODUCTS_RAW                                            │        │
│  │  ─────────────────────                                           │        │
│  │  Columns:                                                        │        │
│  │    S_NO, BRAND_NAME, PRODUCT_ID, PRODUCT_NAME, BRAND_DESC,       │        │
│  │    PRODUCT_SIZE, CURRENCY, MRP, SELLPRICE, DISCOUNT, CATEGORY,   │        │
│  │    _LOADED_AT (audit), _SOURCE_FILE (audit)                      │        │
│  │                                                                  │        │
│  │  Loaded via: COPY INTO with TRY_TO_NUMBER() safe casting         │        │
│  │  Scheduled:  LOAD_PRODUCTS_RAW_TASK (daily 8 AM CT)              │        │
│  └──────────────────────────────┬───────────────────────────────────┘        │
│                                 │                                            │
│                          Transformation:                                     │
│                          - TRIM() all string columns                         │
│                          - Compute DISCOUNT_AMOUNT = MRP - SELLPRICE         │
│                          - Compute DISCOUNT_PERCENT_CALC                     │
│                          - Derive PRICE_SEGMENT (Budget/Mid-Range/Premium)   │
│                          - Filter: WHERE PRODUCT_ID IS NOT NULL              │
│                                 │                                            │
│                                 ▼                                            │
│  ┌──────────────────────────────────────────────────────────────────┐        │
│  │  CURATED.PRODUCTS_CURATED                                        │        │
│  │  ────────────────────────                                        │        │
│  │  Columns:                                                        │        │
│  │    S_NO, BRAND_NAME, PRODUCT_ID, PRODUCT_NAME, BRAND_DESC,       │        │
│  │    PRODUCT_SIZE, CURRENCY, MRP, SELLPRICE, DISCOUNT, CATEGORY,   │        │
│  │    DISCOUNT_AMOUNT, DISCOUNT_PERCENT_CALC, PRICE_SEGMENT,        │        │
│  │    _LOADED_AT, _SOURCE_FILE                                      │        │
│  │                                                                  │        │
│  │  Built via:  CREATE OR REPLACE TABLE ... AS SELECT               │        │
│  │  Scheduled:  REFRESH_PRODUCTS_CURATED_TASK (daily 9 AM CT)       │        │
│  └──────────────────────────────────────────────────────────────────┘        │
│                                                                              │
└───────────────────────────────────────────────────────────────────────────────┘
```

## Layer Descriptions

### 1. Source Layer (AWS S3)
Product CSV files are uploaded to the S3 bucket under the `raw/products/` prefix. This is the single source of truth for incoming data. Files are expected to have a header row and comma-delimited fields.

### 2. Integration Layer (Storage Integration)
`S3_PRODUCT_INT` provides secure, credential-free access from Snowflake to S3. It uses IAM role-based authentication — Snowflake assumes the AWS IAM role via cross-account trust. No AWS keys are stored in Snowflake.

### 3. Staging Layer (External Stage + Raw Table)
- **S3_SALES_STAGE** is an external stage pointing to the S3 prefix, using the storage integration for auth and `CSV_FORMAT` for parsing.
- **PRODUCTS_RAW** receives data via `COPY INTO`. Numeric fields use `TRY_TO_NUMBER()` for safe casting. Audit columns `_LOADED_AT` and `_SOURCE_FILE` track when and from where each row was loaded.

### 4. Curated Layer (Transformed Table)
**PRODUCTS_CURATED** is a full rebuild (CTAS) from the raw table. Transformations applied:
- `TRIM()` on all string columns to remove whitespace
- `DISCOUNT_AMOUNT` = `MRP - SELLPRICE`
- `DISCOUNT_PERCENT_CALC` = `((MRP - SELLPRICE) / NULLIF(MRP, 0)) * 100`, rounded to 2 decimals
- `PRICE_SEGMENT` — categorizes products by sell price:
  - < 500 → Budget
  - 500–1500 → Mid-Range
  - > 1500 → Premium
- Rows with `NULL` PRODUCT_ID are filtered out

### 5. Automation Layer (Snowflake Tasks)
Two independent tasks handle the daily refresh:
1. **LOAD_PRODUCTS_RAW_TASK** — runs at 8:00 AM CT, copies new files from S3 into the raw table
2. **REFRESH_PRODUCTS_CURATED_TASK** — runs at 9:00 AM CT, rebuilds the curated table from raw

The 1-hour gap ensures raw data is fully loaded before curation begins. Both tasks use `PRODUCT_WH` and are created in a suspended state for safety.

## Data Quality Considerations
- `ON_ERROR = 'CONTINUE'` ensures partial file failures don't block the entire load
- `ERROR_ON_COLUMN_COUNT_MISMATCH = FALSE` tolerates minor CSV structural variations
- `REPLACE_INVALID_CHARACTERS = TRUE` handles encoding issues in source files
- `NULLIF(MRP, 0)` prevents division-by-zero in discount percentage calculation
- `WHERE PRODUCT_ID IS NOT NULL` filters out incomplete records in curation
