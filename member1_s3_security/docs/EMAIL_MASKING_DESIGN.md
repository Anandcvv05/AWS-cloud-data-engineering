# Sensitive Customer Email Masking Design

**Author:** Tanya (Member 1 – S3 & Security Engineer)  
**Applies To:** Customer PII across `raw/batch/customers/`, `raw/streaming/events/`, and `curated/customers_masked/`.

---

## 1. Purpose & Compliance Goal

Customer email addresses are **Personally Identifiable Information (PII)**. Under data minimization principles (GDPR Art. 5(1)(c), India DPDP Act 2023), downstream analytics users and BI dashboards must **never** receive raw customer email addresses.

This document defines:
1. Where raw emails are allowed (encrypted) vs. prohibited.
2. How emails must be masked and tokenized during ETL.
3. Exact reference code for Member 2 (ingestion) and Member 3 (PySpark).

---

## 2. Zone-by-Zone Data Handling

| Zone | Email Column State | Permitted Roles | Notes |
| :--- | :--- | :--- | :--- |
| `raw/batch/customers/` | Raw, encrypted at rest with **SSE-KMS** | Member 1, Member 2 (write-only), Member 3 (read-only) | Never exposed to Member 4 or Athena. |
| `quarantine/` | Masked in error logs / raw payload KMS-encrypted | Member 1, Member 2, Member 3 | Keep stack traces and CloudWatch logs free of raw emails. |
| `curated/customers_masked/` | **Masked (`email_masked`) + Salted Hash (`email_token`)** | Member 1, Member 3, Member 4 (read-only) | Raw `email` column MUST be dropped before writing Parquet. |
| CloudWatch / Ingestion Logs | **Masked only** | All authorized ops roles | Never print raw PII to stdout or log files. |

---

## 3. Masking Strategies

We apply a **dual-column strategy** in `curated/customers_masked/`:

### Strategy A: Partial Masking (`email_masked`) — For Human Display
- Preserves the domain (in lowercase) for aggregate domain analytics (e.g., corporate vs. personal accounts) while obscuring the local part.
- Rules:
  - Missing / `NULL` / invalid format → `***INVALID***`
  - Local part length `1` → `*@domain`
  - Local part length `2` → `<first>*@domain`
  - Local part length `>= 3` → `<first>***<last>@domain`

### Strategy B: Deterministic Salted SHA-256 Token (`email_token`) — For Joins & Deduplication
- Formula: `SHA-256(salt + ":" + lower(trim(email)))`
- Enables exact deduplication and cross-table joins across orders/payments/customers **without** exposing the raw email.
- **Salt Management:** Store the salt in **AWS Secrets Manager** (or SSM Parameter Store `SecureString`), encrypted with KMS. **Never** commit the production salt to Git.

---

## 4. Test Vectors (Verification Table)

| Input (`email`) | `email_masked` | `email_token` behavior |
| :--- | :--- | :--- |
| `tanya.singh@example.com` | `t***h@example.com` | 64-char hex SHA-256 |
| `anand.kumar@gmail.com` | `a***r@gmail.com` | 64-char hex SHA-256 |
| `ab@company.org` | `a*@company.org` | 64-char hex SHA-256 |
| `x@domain.in` | `*@domain.in` | 64-char hex SHA-256 |
| `not-an-email` | `***INVALID***` | `""` (route row to `quarantine/invalid_records/`) |
| `""` or `NULL` | `***INVALID***` | `""` (route row to `quarantine/invalid_records/`) |

---

## 5. Reference Implementation

### 5.1 Python (Member 2 & Unit Testing)
See [`scripts/email_masking_reference.py`](../scripts/email_masking_reference.py) for the reusable, zero-dependency implementation (`mask_email_partial` and `tokenize_email_sha256`).

### 5.2 PySpark Transformation Snippet (For Member 3 – Lokeshwar)
```python
from pyspark.sql import functions as F

email_regex = r"^[^@\s]+@[^@\s]+\.[^@\s]+$"

def apply_email_masking(df, salt: str, email_col: str = "email"):
    cleaned = F.trim(F.col(email_col))
    local = F.split(cleaned, "@").getItem(0)
    domain = F.lower(F.split(cleaned, "@").getItem(1))
    is_valid = cleaned.isNotNull() & cleaned.rlike(email_regex)

    masked_local = (
        F.when(F.length(local) == 1, F.lit("*"))
         .when(F.length(local) == 2, F.concat(F.substring(local, 1, 1), F.lit("*")))
         .otherwise(F.concat(F.substring(local, 1, 1), F.lit("***"), F.substring(local, -1, 1)))
    )

    return (
        df.withColumn("email_masked", F.when(is_valid, F.concat(masked_local, F.lit("@"), domain)).otherwise(F.lit("***INVALID***")))
          .withColumn("email_token", F.when(is_valid, F.sha2(F.concat(F.lit(f"{salt}:"), F.lower(cleaned)), 256)).otherwise(F.lit("")))
          .drop(email_col)  # Crucial: drop raw email before writing to curated/
    )
```

### 5.3 Athena Verification Query (For Member 4 – Jabi)
Run against `curated/customers_masked/` to confirm zero raw emails leaked:
```sql
SELECT
    COUNT(*) AS total_rows,
    SUM(CASE WHEN email_masked LIKE '%***%' OR email_masked LIKE '%*@%' THEN 1 ELSE 0 END) AS properly_masked_rows,
    SUM(CASE WHEN email_masked = '***INVALID***' THEN 1 ELSE 0 END) AS invalid_masked_rows
FROM hcl7_curated_db.customers_masked;
```

---

## 6. Security Checklist for Code Reviews

- [ ] Raw `email` column is dropped before writing Parquet to `curated/`.
- [ ] `salt` is injected from AWS Secrets Manager / environment variable, not hardcoded.
- [ ] Application logs never emit raw customer email addresses.
- [ ] Member 4's Athena role has **no** permission to read `raw/` or `quarantine/`.
- [ ] Automated test confirms `tanya.singh@example.com` masks to `t***h@example.com`.
