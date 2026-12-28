# AWS Console Screenshot Capture Guide (Member 1 – Tanya)

After deploying the stack with [`deploy_aws_s3_security.sh`](../scripts/deploy_aws_s3_security.sh) or [`s3_datalake_security_stack.yaml`](../cloudformation/s3_datalake_security_stack.yaml), capture the screenshots below and save them into `member1_s3_security/screenshots/`.

> **Tip:** Blur or crop your 12-digit AWS Account ID and any access keys before sharing screenshots in slides or Git.

| # | Filename | AWS Console Path | What Must Be Visible |
| :-: | :--- | :--- | :--- |
| 1 | `01_s3_bucket_overview.png` | **S3 → Buckets → `hcl7-ecommerce-datalake-*`** | Bucket name, region (`ap-south-1`), and top-level folders: `raw/`, `quarantine/`, `curated/`, `logs/`, `scripts/`. |
| 2 | `02_s3_zones_expanded.png` | **S3 → Bucket → `raw/`, `quarantine/`, `curated/`** | Sub-prefixes (`batch/`, `streaming/`, `ledger/`, `invalid_records/`, `duplicates/`, `customers_masked/`, `athena_results/`). |
| 3 | `03_s3_versioning_enabled.png` | **S3 → Bucket → Properties → Bucket Versioning** | Status clearly showing **Enabled**. |
| 4 | `04_s3_encryption_kms.png` | **S3 → Bucket → Properties → Default encryption** | Encryption type **SSE-KMS**, key alias `alias/hcl7-datalake-kms-key`, Bucket Key **Enabled**. |
| 5 | `05_s3_block_public_access.png` | **S3 → Bucket → Permissions → Block public access** | All 4 checkboxes **On** (`Block all public access`). |
| 6 | `06_s3_bucket_policy.png` | **S3 → Bucket → Permissions → Bucket policy** | JSON policy showing `DenyInsecureTransport`, `DenyUnencryptedObjectUploads`, and `DenyAnalyticsRoleAccessToRawAndQuarantine`. |
| 7 | `07_s3_lifecycle_rules.png` | **S3 → Bucket → Management → Lifecycle rules** | Rules for `RawZoneLifecycle`, `QuarantineZoneLifecycle`, `CuratedZoneLifecycle`, `AthenaQueryResultsCleanup`. |
| 8 | `08_iam_roles_list.png` | **IAM → Roles** | `hcl7-role-ingestion-member2`, `hcl7-role-pyspark-glue-member3`, `hcl7-role-analytics-athena-member4` (and inline policies). |
| 9 | `09_kms_key_rotation.png` | **AWS KMS → Customer managed keys → `hcl7-datalake-kms-key`** | Key status **Enabled** and **Automatic key rotation** enabled. |
| 10 | `10_access_denied_test.png` | **CloudShell / CLI test** | Output showing `AccessDenied` when Member 4 role tries `aws s3 ls s3://<BUCKET>/raw/` and `AccessDenied` on plain HTTP (`http://`). |
