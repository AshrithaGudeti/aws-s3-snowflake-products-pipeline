# Environment-Specific Configuration Notes

This file documents which values in the SQL scripts are environment-specific and should be parameterized or updated when deploying to a different environment (e.g., dev, staging, production).

## Values That Must Be Updated Per Environment

### sql/01_database_schema_setup.sql
| Value | Current | Notes |
|---|---|---|
| `AWS_PIPELINE_DB` | `AWS_PIPELINE_DB` | Database name may differ per environment |
| `PRODUCT_WH` | X-Small, auto-suspend 60s | Size may vary by environment workload |

### sql/02_storage_integration.sql
| Value | Current | Notes |
|---|---|---|
| `STORAGE_AWS_ROLE_ARN` | `arn:aws:iam::<YOUR_AWS_ACCOUNT_ID>:role/<YOUR_ROLE_NAME>` | **PLACEHOLDER** replace with your AWS account ID and IAM role |
| `STORAGE_ALLOWED_LOCATIONS` | `s3://<YOUR_BUCKET>/<YOUR_PREFIX>/` | **PLACEHOLDER** replace with your S3 bucket and prefix |

### sql/03_file_format_and_stage.sql
| Value | Current | Notes |
|---|---|---|
| Stage URL | `s3://<YOUR_BUCKET>/<YOUR_PREFIX>/` | **PLACEHOLDER** must match STORAGE_ALLOWED_LOCATIONS above |
| `STORAGE_INTEGRATION` | `S3_PRODUCT_INT` | Integration name update if using a different integration per env |

### sql/08_tasks.sql
| Value | Current | Notes |
|---|---|---|
| `WAREHOUSE` | `PRODUCT_WH` | Warehouse may differ per environment |
| `SCHEDULE` (load task) | `0 8 * * * America/Chicago` | Cron schedule adjust for environment timezone or cadence |
| `SCHEDULE` (curated task) | `0 9 * * * America/Chicago` | Must run after the load task completes |

## Secrets — NEVER Commit These

The following values should **never** be stored in version control:

- **AWS Access Key ID / Secret Access Key** - not used in this project (IAM role-based auth), but never commit if added
- **Snowflake username / password** - use SSO, key-pair auth, or environment variables
- **IAM role ARNs with full account IDs** - the storage integration script uses a placeholder for this reason
- **S3 bucket names with sensitive naming conventions** - consider if bucket names reveal internal infrastructure

## Config File

A ready-to-use template is provided at:

```
config/pipeline_config.template.env
```

**Setup steps:**
1. Copy the template to a live config file: `cp config/pipeline_config.template.env config/pipeline_config.env`
2. Edit `config/pipeline_config.env` with your actual environment values
3. The live file (`pipeline_config.env`) is git-ignored and will **never** be committed

## Recommended Approach for Multi-Environment Deployment

1. Use a templating tool (e.g., Jinja2, envsubst, or Snowflake CLI variables) to replace placeholders at deploy time
2. Source your config before running scripts: `source config/pipeline_config.env`
3. Use `envsubst` to inject values into SQL templates if automating deployments
