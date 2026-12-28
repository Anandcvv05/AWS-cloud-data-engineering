# S3 Data Lake & Security Architecture

**Author:** Tanya (Member 1 – S3 & Security Engineer)  
**Project:** HCL7 – E-Commerce Data Lake  
**Target Bucket:** `hcl7-ecommerce-datalake-<ACCOUNT_ID>-<REGION>` (default region: `ap-south-1`)

---

## 1. Architecture Overview

The data lake follows a **multi-zone S3 architecture** with defense-in-depth security controls enforced at the bucket, KMS key, and IAM role layers.

```mermaid
flowchart LR
    subgraph Sources["Data Sources (Member 2 - Anand)"]
        B["Batch CSV\n(orders, payments,\ncustomers, inventory)"]
        S["Streaming JSON\nEvents"]
    end

    subgraph S3["S3 Data Lake (SSE-KMS + Versioning + Block Public Access)"]
        RAW["raw/\nImmutable Zone\n(Raw PII Encrypted)"]
        QUA["quarantine/\nInvalid / Duplicate /\nSchema Mismatch"]
        CUR["curated/\nSnappy Parquet\n(Masked Customer Emails)"]
        LOG["logs/\nS3 Access & CloudTrail"]
    end

    subgraph ETL["ETL Layer (Member 3 - Lokeshwar)"]
        GLUE["AWS Glue / PySpark\nValidate, Deduplicate,\nMask Email"]
    end

    subgraph BI["Analytics Layer (Member 4 - Jabi)"]
        ATH["Athena SQL\n& CloudWatch"]
    end

    KMS["AWS KMS CMK\nalias/hcl7-datalake-kms-key\n(Annual Rotation)"]

    B --> RAW
    S --> RAW
    B -. Invalid .-> QUA
    RAW --> GLUE
    GLUE -. Rejected .-> QUA
    GLUE --> CUR
    CUR --> ATH
    KMS -. Encrypt / Decrypt .-> S3
```

---

## 2. S3 Zone Design & Folder Structure

| Zone | Prefix | Data Format | Partitioning | Classification | Purpose |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Raw** | `raw/` | CSV, JSON | `ingest_date=YYYY-MM-DD/` | Confidential (Raw PII) | Immutable landing zone for batch datasets, streaming events, and ingestion ledger (`raw/ledger/`). |
| **Quarantine** | `quarantine/` | JSON, CSV | `ingest_date=YYYY-MM-DD/` | Restricted | Isolates invalid records, duplicates, schema mismatches, and ingestion errors for triage. |
| **Curated** | `curated/` | Parquet (Snappy) | `year=YYYY/month=MM/` | Internal (PII Masked) | Cleaned, deduplicated, analytics-ready tables (`orders`, `payments`, `customers_masked`, `inventory`), quality reports, and Athena results. |
| **Logs** | `logs/` | GZIP, JSON | Date-based | Restricted | Immutable S3 server access logs and CloudTrail data event audit logs. |
| **Scripts** | `scripts/` | PY, SQL, JSON | By module | Internal | Versioned ingestion and Glue PySpark deployment artifacts. |

Machine-readable specification: [`s3-datalake/config/bucket_structure.json`](../../s3-datalake/config/bucket_structure.json).

---

## 3. Versioning Strategy

Configured in [`policies/versioning_config.json`](../policies/versioning_config.json):

- **Status:** `Enabled` at the bucket level.
- **Why:** Protects against accidental overwrites and logical corruption in `raw/`, enables point-in-time recovery, and preserves an audit trail of pipeline reruns.
- **Delete protection:** Non-admin roles are explicitly denied `s3:DeleteObject` and `s3:DeleteObjectVersion` on `raw/*` and `logs/*`.
- **Cost control via lifecycle rules** ([`policies/lifecycle_rules.json`](../policies/lifecycle_rules.json)):
  - `raw/`: noncurrent versions expire after **90 days**.
  - `quarantine/`: noncurrent versions expire after **30 days**; current objects expire after **180 days**.
  - `curated/`: noncurrent versions expire after **180 days**.
  - `curated/athena_results/`: temporary query output files expire after **14 days**.
  - Incomplete multipart uploads abort automatically after **7 days**.

> **Note:** `MFADelete` is set to `Disabled` for automated CLI/CloudFormation provisioning; in production enterprise accounts, enable `MFADelete` using the root account hardware/virtual MFA device.

---

## 4. Encryption Design

Configured in [`policies/encryption_config.json`](../policies/encryption_config.json) and [`policies/kms_key_policy.json`](../policies/kms_key_policy.json).

### 4.1 Encryption at Rest
- **Algorithm:** `aws:kms` (Server-Side Encryption with AWS KMS Customer Managed Key).
- **Key Alias:** `alias/hcl7-datalake-kms-key`.
- **Automatic Rotation:** Enabled (`EnableKeyRotation: true`, annual automatic rotation).
- **S3 Bucket Keys:** `BucketKeyEnabled: true` — reduces KMS API request costs by up to ~99% while preserving full KMS access-control and CloudTrail auditability.
- **Upload Enforcement:** Bucket policy statements `DenyUnencryptedObjectUploads` and `DenyIncorrectKMSKey` reject any `PutObject` that does not use `aws:kms` with the approved CMK.

### 4.2 Encryption in Transit
- Bucket policy statement `DenyInsecureTransport` blocks all HTTP requests (`aws:SecureTransport: false`).
- Bucket policy statement `DenyOutdatedTLS` rejects connections using TLS versions older than **1.2** (`s3:TlsVersion < 1.2`).

---

## 5. Access Control Matrix (Least Privilege)

| IAM Role | Owner | `raw/` | `quarantine/` | `curated/` | `curated/athena_results/` | `logs/` | `scripts/` | KMS Permissions |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `hcl7-role-security-admin-member1` | Tanya | Full | Full | Full | Full | Full | Full | Manage key & policy |
| `hcl7-role-ingestion-member2` | Anand | Write / Read (no delete) | Write / Read (no delete) | **DENY** | **DENY** | **DENY** | Read (`ingestion/`) | Encrypt only |
| `hcl7-role-pyspark-glue-member3` | Lokeshwar | Read only | Write / Read | Write / Read | — | **DENY** | Read (`glue/`) | Encrypt / Decrypt |
| `hcl7-role-analytics-athena-member4` | Jabi | **DENY** | **DENY** | Read only | Write / Read | **DENY** | **DENY** | Decrypt / Encrypt (results) |

---

## 6. Access Restrictions & Defense-in-Depth

1. **S3 Block Public Access (all 4 enabled):** `BlockPublicAcls`, `IgnorePublicAcls`, `BlockPublicPolicy`, and `RestrictPublicBuckets` are all `true` ([`policies/public_access_block.json`](../policies/public_access_block.json)).
2. **ACL & Policy Tamper Protection:** `DenyPublicACLsAndPolicies` blocks non-admin principals from altering ACLs or disabling Public Access Block.
3. **Zone Isolation for Analytics:** Both the bucket policy (`DenyAnalyticsRoleAccessToRawAndQuarantine`) and Member 4's IAM policy explicitly deny read/write/delete access to `raw/*` and `quarantine/*`, ensuring analysts only query masked, curated data.
4. **MFA Enforcement for Human Analytics Role:** `trust_policy_athena_analytics.json` requires `aws:MultiFactorAuthPresent: true` to assume `hcl7-role-analytics-athena-member4`.
5. **Immutable Audit Trail:** `DenyDeletionOfRawAndAuditLogs` prevents deletion of `raw/*` and `logs/*` by any non-admin role.

---

## 7. Threat Model & Mitigations

| Risk / Threat | Mitigation Control |
| :--- | :--- |
| Accidental public bucket exposure | All 4 Block Public Access flags + `DenyPublicACLsAndPolicies` |
| Credential sniffing / downgrade attacks | `DenyInsecureTransport` + `DenyOutdatedTLS` (TLS ≥ 1.2) |
| Unencrypted PII written to S3 | Default SSE-KMS + `DenyUnencryptedObjectUploads` + `DenyIncorrectKMSKey` |
| Analyst viewing unmasked customer emails | Explicit `Deny` on `raw/*` & `quarantine/*` for Member 4 + mandatory masking in `curated/customers_masked/` |
| Accidental overwrite or ransomware deletion | S3 Versioning enabled + `DenyDeletionOfRawAndAuditLogs` |
| Unbounded storage cost growth | Zone-based S3 lifecycle transitions (`STANDARD_IA`, `GLACIER_IR`) and multipart abort after 7 days |

---

## 8. Deployment & Verification

- **Local validation (no AWS account required):**
  ```powershell
  .\member1_s3_security\scripts\setup_s3_datalake.ps1
  ```
- **AWS CLI deployment:**
  ```bash
  export AWS_ACCOUNT_ID="123456789012"
  export AWS_REGION="ap-south-1"
  ./member1_s3_security/scripts/deploy_aws_s3_security.sh
  ```
- **CloudFormation deployment:**
  ```bash
  aws cloudformation deploy \
    --template-file member1_s3_security/cloudformation/s3_datalake_security_stack.yaml \
    --stack-name hcl7-s3-datalake-security \
    --capabilities CAPABILITY_NAMED_IAM
  ```
