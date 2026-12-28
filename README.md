# AWS-cloud-data-engineering

**HCL7 — Secure E-Commerce Data Lake Project**  
End-to-end AWS S3 Data Lake architecture covering security & governance, batch/streaming ingestion, PySpark transformation & data quality, and SQL analytics & monitoring.

![S3 Security Architecture](member1_s3_security/diagrams/s3_security_architecture.svg)

---

## Team & Responsibilities

| Member | Name | Role | Directory | Status |
| :--- | :--- | :--- | :--- | :--- |
| **Member 1** | **Tanya Singh** | S3 & Security Engineer | [`member1_s3_security/`](member1_s3_security/README.md) | ✅ Complete |
| **Member 2** | **Anand** | Data Ingestion Engineer | `member2_ingestion/` *(upcoming)* | ⏳ Pending |
| **Member 3** | **Lokeshwar** | PySpark Data Engineer | `member3_pyspark/` *(upcoming)* | ⏳ Pending |
| **Member 4** | **Jabi** | Analytics & Monitoring Engineer | `member4_analytics/` *(upcoming)* | ⏳ Pending |

---

## S3 Data Lake Structure (`s3-datalake/`)

Local mirror of the target S3 bucket (`hcl7-ecommerce-datalake-<account-id>-ap-south-1`):

```text
s3-datalake/
├── config/
│   └── bucket_structure.json       # Machine-readable zone, prefix & lifecycle spec
├── raw/                            # Zone 1: Immutable source data (CSV/JSON)
│   ├── batch/{orders,payments,customers,inventory}/
│   ├── streaming/events/
│   └── ledger/                     # Ingestion manifest / ledger
├── quarantine/                     # Zone 2: Invalid, duplicate & malformed records
│   ├── invalid_records/
│   ├── duplicates/
│   ├── schema_mismatch/
│   └── ingestion_errors/
├── curated/                        # Zone 3: Cleaned Parquet + masked PII
│   ├── orders/
│   ├── payments/
│   ├── customers_masked/
│   ├── inventory/
│   ├── quality_reports/
│   └── athena_results/
├── logs/                           # Immutable audit & access logs
│   ├── s3_access_logs/
│   └── cloudtrail/
└── scripts/                        # Pipeline scripts
    ├── ingestion/
    └── glue/
```

---

## Member 1 Highlights (S3 & Security Architecture)

- **Multi-zone S3 Data Lake:** `raw/`, `quarantine/`, `curated/`, `logs/`, and `scripts/` with machine-readable config.
- **Encryption & Versioning:** S3 Versioning enabled, default SSE-KMS (`alias/hcl7-datalake-kms-key`) with S3 Bucket Keys, annual key rotation, and TLS ≥ 1.2 enforced.
- **Least-Privilege IAM & Bucket Policies:** Dedicated IAM roles and trust policies for Member 1 (Admin), Member 2 (Ingestion), Member 3 (Glue/PySpark), and Member 4 (Athena Analytics with MFA + explicit `Deny` on `raw/` and `quarantine/`).
- **Access Restrictions:** All 4 S3 Block Public Access flags enabled, delete protection on `raw/` and `logs/`, and zone-based lifecycle rules.
- **PII Protection:** Complete sensitive customer email masking design (`t***h@example.com` + salted SHA-256 tokenization) with Python & PySpark reference implementations.
- **Infrastructure as Code:** Ready-to-deploy AWS CloudFormation stack and AWS CLI deployment script.

See [`member1_s3_security/README.md`](member1_s3_security/README.md) for full details.

---

## Quick Start

### 1. Validate Locally (No AWS Account Required)
```powershell
.\member1_s3_security\scripts\setup_s3_datalake.ps1
```

### 2. Deploy to AWS (Optional)
Using AWS CLI:
```bash
export AWS_ACCOUNT_ID="123456789012"
export AWS_REGION="ap-south-1"
./member1_s3_security/scripts/deploy_aws_s3_security.sh
```

Or using CloudFormation:
```bash
aws cloudformation deploy \
  --template-file member1_s3_security/cloudformation/s3_datalake_security_stack.yaml \
  --stack-name hcl7-s3-datalake-security \
  --capabilities CAPABILITY_NAMED_IAM
```

---

## Documentation Index

- [Member 1 Overview](member1_s3_security/README.md)
- [Security Architecture](member1_s3_security/docs/SECURITY_ARCHITECTURE.md)
- [Customer Email Masking Design](member1_s3_security/docs/EMAIL_MASKING_DESIGN.md)
- [Handover to Member 2 (Anand)](member1_s3_security/docs/HANDOVER_MEMBER2.md)
- [AWS Console Screenshot Guide](member1_s3_security/docs/SCREENSHOT_GUIDE.md)
- [Architecture Diagram (SVG)](member1_s3_security/diagrams/s3_security_architecture.svg)
