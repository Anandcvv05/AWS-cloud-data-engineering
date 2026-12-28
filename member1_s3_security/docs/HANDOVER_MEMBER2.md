# Handover Document: Member 1 (Tanya) → Member 2 (Anand)

**From:** Member 1 – Tanya Singh (S3 & Security Engineer)  
**To:** Member 2 – Anand (Data Ingestion Engineer)  
**Project:** HCL7 – Secure E-Commerce Data Lake  
**Repository:** `https://github.com/Anandcvv05/AWS-cloud-data-engineering`

---

## 1. What Is Already Ready for You

1. **S3 Data Lake folder structure** is set up locally in [`s3-datalake/`](../../s3-datalake/) (mirroring the target AWS S3 bucket `hcl7-ecommerce-datalake-<ACCOUNT_ID>-ap-south-1`).
2. **Zone specification** is defined in [`s3-datalake/config/bucket_structure.json`](../../s3-datalake/config/bucket_structure.json).
3. **IAM role & least-privilege policy** prepared for ingestion:
   - Role name: `hcl7-role-ingestion-member2`
   - Policy: [`iam_policy_member2_ingestion.json`](../policies/iam_policy_member2_ingestion.json)
   - Trust policy: [`trust_policy_ec2_ingestion.json`](../policies/trust_policy_ec2_ingestion.json)
4. **Email masking reference utility** (for safe logging — never log raw customer emails):
   - [`member1_s3_security/scripts/email_masking_reference.py`](../scripts/email_masking_reference.py)
   - Full specification: [`EMAIL_MASKING_DESIGN.md`](EMAIL_MASKING_DESIGN.md)

---

## 2. Where You Must Write Data

Use the exact prefixes below (locally under `s3-datalake/`, or on AWS under `s3://<BUCKET_NAME>/`):

| Data Type | Target Path | Format | Partitioning Convention |
| :--- | :--- | :--- | :--- |
| Batch Orders | `s3-datalake/raw/batch/orders/` | CSV | `ingest_date=YYYY-MM-DD/` |
| Batch Payments | `s3-datalake/raw/batch/payments/` | CSV | `ingest_date=YYYY-MM-DD/` |
| Batch Customers | `s3-datalake/raw/batch/customers/` | CSV | `ingest_date=YYYY-MM-DD/` |
| Batch Inventory | `s3-datalake/raw/batch/inventory/` | CSV | `ingest_date=YYYY-MM-DD/` |
| Streaming Events | `s3-datalake/raw/streaming/events/` | JSON / JSONL | `ingest_date=YYYY-MM-DD/` |
| Ingestion Ledger / Manifest | `s3-datalake/raw/ledger/` | JSON / CSV | File-level manifest |
| Invalid Records | `s3-datalake/quarantine/invalid_records/` | JSON / CSV | `ingest_date=YYYY-MM-DD/` |
| Duplicate Files / Events | `s3-datalake/quarantine/duplicates/` | JSON / CSV | `ingest_date=YYYY-MM-DD/` |
| Schema Mismatches | `s3-datalake/quarantine/schema_mismatch/` | JSON / CSV | `ingest_date=YYYY-MM-DD/` |
| Ingestion Errors | `s3-datalake/quarantine/ingestion_errors/` | JSON / CSV | `ingest_date=YYYY-MM-DD/` |
| Your Scripts *(optional copy)* | `s3-datalake/scripts/ingestion/` | `.py` | Keep main code in `member2_ingestion/` |

> **Do NOT write to `curated/` or `logs/`.** Those zones are restricted by IAM policy (`DenyCuratedAndDelete`).

---

## 3. Your Access Permissions (`hcl7-role-ingestion-member2`)

| Zone | Allowed | Denied |
| :--- | :--- | :--- |
| `raw/batch/*`, `raw/streaming/*`, `raw/ledger/*` | `PutObject`, `GetObject`, `ListBucket` | `DeleteObject`, `DeleteObjectVersion` |
| `quarantine/*` | `PutObject`, `GetObject`, `ListBucket` | `DeleteObject`, `DeleteObjectVersion` |
| `scripts/ingestion/*` | `GetObject`, `ListBucket` | Write / Delete |
| `curated/*` | — | **Explicit DENY** (owned by Member 3) |
| `logs/*` | — | **Explicit DENY** (owned by Member 1) |
| AWS KMS | `Encrypt`, `GenerateDataKey`, `DescribeKey` | `Decrypt` outside S3 upload flow |

---

## 4. Security Rules to Follow in Your Ingestion Scripts

1. **Preserve both timestamps** on every record:
   - `event_time` (ISO-8601 UTC from source)
   - `ingestion_time` (ISO-8601 UTC when ingested)
2. **Never delete or overwrite raw files** — route duplicates to `quarantine/duplicates/` and record them in `raw/ledger/`.
3. **Never log raw customer emails** — import and reuse `mask_email_partial()` from [`email_masking_reference.py`](../scripts/email_masking_reference.py) whenever printing error messages or debug logs:
   ```python
   from member1_s3_security.scripts.email_masking_reference import mask_email_partial

   print(f"Skipping invalid record for {mask_email_partial(row.get('email'))}")
   ```
4. **If deploying to AWS S3:**
   - Always use HTTPS (HTTP is blocked by `DenyInsecureTransport`).
   - Always send SSE-KMS encryption headers (or rely on the bucket default with `alias/hcl7-datalake-kms-key`).
5. **Put your Member 2 deliverables** inside a new top-level folder `member2_ingestion/` and commit with a clear message (e.g., `Member 2: ...`). Do **not** modify `member1_s3_security/`.

---

## 5. Recommended Ingestion Ledger Schema (`raw/ledger/`)

To make handoff smooth for **Member 3 (Lokeshwar)** and **Member 4 (Jabi)**, include these fields in your ingestion manifest:

```json
{
  "run_id": "2026-12-28T10:00:00Z_batch_orders",
  "source_file": "orders_2026_12_28.csv",
  "file_hash_sha256": "<sha256>",
  "dataset": "orders",
  "ingestion_mode": "batch",
  "target_path": "raw/batch/orders/ingest_date=2026-12-28/orders_2026_12_28.csv",
  "records_received": 1000,
  "records_valid": 965,
  "records_quarantined": 25,
  "records_duplicate": 10,
  "status": "SUCCESS",
  "ingestion_time": "2026-12-28T10:00:05Z"
}
```

---

## 6. Quick Checklist Before Pushing Member 2 Work

- [ ] Pull latest `main` before starting (`git pull origin main`).
- [ ] Run `.\member1_s3_security\scripts\setup_s3_datalake.ps1` if you want to verify all folders and policies.
- [ ] Save datasets/outputs under `s3-datalake/raw/` and `s3-datalake/quarantine/`.
- [ ] Keep all Python scripts, simulator, and docs under `member2_ingestion/`.
- [ ] Verify no secrets, AWS keys, or unmasked customer emails are logged or committed.
- [ ] Commit and push your work, then share a handover note for **Member 3 (Lokeshwar)**.
