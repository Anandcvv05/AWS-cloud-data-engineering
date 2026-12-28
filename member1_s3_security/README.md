# Member 1 – S3 & Security Engineer (Tanya)

This directory contains the complete S3 Data Lake architecture, least-privilege IAM policies, bucket security policies, KMS encryption design, email masking specification, provisioning scripts, CloudFormation IaC template, and architecture diagram for the **HCL7 E-Commerce Data Lake**.

## Checklist of Assigned Tasks

| Task | Status | Evidence / File |
| :--- | :--- | :--- |
| Create S3 bucket structure | Done | [`../../s3-datalake/`](../../s3-datalake/), [`bucket_structure.json`](../../s3-datalake/config/bucket_structure.json) |
| Create `raw`, `quarantine`, and `curated` zones | Done | `s3-datalake/raw/`, `s3-datalake/quarantine/`, `s3-datalake/curated/` |
| Configure versioning and encryption design | Done | [`versioning_config.json`](policies/versioning_config.json), [`encryption_config.json`](policies/encryption_config.json), [`kms_key_policy.json`](policies/kms_key_policy.json) |
| Configure IAM roles and bucket policies | Done | [`policies/`](policies/) (all 4 role policies, 3 trust policies, bucket policy) |
| Implement access restrictions | Done | [`public_access_block.json`](policies/public_access_block.json), [`bucket_policy.json`](policies/bucket_policy.json), explicit `Deny` statements |
| Document sensitive customer email masking | Done | [`docs/EMAIL_MASKING_DESIGN.md`](docs/EMAIL_MASKING_DESIGN.md), [`scripts/email_masking_reference.py`](scripts/email_masking_reference.py) |
| Deliverables: architecture diagram & screenshot guide | Done | [`diagrams/s3_security_architecture.svg`](diagrams/s3_security_architecture.svg), [`docs/SCREENSHOT_GUIDE.md`](docs/SCREENSHOT_GUIDE.md) |

## Directory Index

```text
member1_s3_security/
├── README.md
├── policies/
│   ├── bucket_policy.json
│   ├── kms_key_policy.json
│   ├── iam_policy_member1_security_admin.json
│   ├── iam_policy_member2_ingestion.json
│   ├── iam_policy_member3_pyspark_glue.json
│   ├── iam_policy_member4_analytics_athena.json
│   ├── trust_policy_ec2_ingestion.json
│   ├── trust_policy_glue.json
│   ├── trust_policy_athena_analytics.json
│   ├── lifecycle_rules.json
│   ├── public_access_block.json
│   ├── versioning_config.json
│   └── encryption_config.json
├── cloudformation/
│   └── s3_datalake_security_stack.yaml
├── scripts/
│   ├── setup_s3_datalake.ps1
│   ├── deploy_aws_s3_security.sh
│   └── email_masking_reference.py
├── docs/
│   ├── SECURITY_ARCHITECTURE.md
│   ├── EMAIL_MASKING_DESIGN.md
│   ├── HANDOVER_MEMBER2.md
│   └── SCREENSHOT_GUIDE.md
├── diagrams/
│   └── s3_security_architecture.svg
└── screenshots/                # Drop live AWS Console screenshots here after deploy
```

## Handoff to Team Members

- **Member 2 (Anand – Ingestion):** Use role `hcl7-role-ingestion-member2`. Write batch CSVs to `s3://<BUCKET>/raw/batch/<entity>/ingest_date=YYYY-MM-DD/`, streaming JSON events to `raw/streaming/events/`, ledger manifests to `raw/ledger/`, and invalid/duplicate records to `quarantine/`. Never log raw emails — reuse `scripts/email_masking_reference.py`.
- **Member 3 (Lokeshwar – PySpark/Glue):** Use role `hcl7-role-pyspark-glue-member3`. Read from `raw/`, separate rejected rows into `quarantine/`, write compressed Parquet to `curated/`, and apply the email masking rules from `docs/EMAIL_MASKING_DESIGN.md` before writing `curated/customers_masked/`.
- **Member 4 (Jabi – Analytics/Monitoring):** Use role `hcl7-role-analytics-athena-member4` (MFA required). Query **only** `curated/` tables via Athena and write query outputs to `curated/athena_results/`. Direct access to `raw/` and `quarantine/` is explicitly denied.
