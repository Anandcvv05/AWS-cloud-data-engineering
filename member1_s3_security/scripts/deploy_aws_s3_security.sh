#!/usr/bin/env bash
# ==============================================================================
# HCL7 - Member 1 (Tanya): AWS S3 Data Lake & Security Deployment Script
# ==============================================================================
# Usage:
#   export AWS_ACCOUNT_ID="123456789012"
#   export AWS_REGION="ap-south-1"
#   ./deploy_aws_s3_security.sh
# ==============================================================================

set -euo pipefail

ACCOUNT_ID="${AWS_ACCOUNT_ID:?Set AWS_ACCOUNT_ID before running}"
REGION="${AWS_REGION:-ap-south-1}"
BUCKET_NAME="hcl7-ecommerce-datalake-${ACCOUNT_ID}-${REGION}"
KMS_ALIAS="alias/hcl7-datalake-kms-key"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
POLICIES_DIR="${SCRIPT_DIR}/../policies"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

echo "=== Deploying HCL7 S3 Data Lake: s3://${BUCKET_NAME} (${REGION}) ==="

# 1. Create KMS Customer Managed Key (with annual rotation enabled)
echo "[1/8] Creating KMS key ${KMS_ALIAS}..."
KMS_KEY_ID=$(aws kms create-key \
  --region "${REGION}" \
  --description "HCL7 E-Commerce Data Lake SSE-KMS key" \
  --query 'KeyMetadata.KeyId' \
  --output text)

aws kms create-alias \
  --region "${REGION}" \
  --alias-name "${KMS_ALIAS}" \
  --target-key-id "${KMS_KEY_ID}"

aws kms enable-key-rotation \
  --region "${REGION}" \
  --key-id "${KMS_KEY_ID}"

# Helper to replace template placeholders
render_policy() {
  local src="$1"
  local dst="$2"
  sed -e "s|<BUCKET_NAME>|${BUCKET_NAME}|g" \
      -e "s|<ACCOUNT_ID>|${ACCOUNT_ID}|g" \
      -e "s|<REGION>|${REGION}|g" \
      -e "s|<KMS_KEY_ID>|${KMS_KEY_ID}|g" \
      "$src" > "$dst"
}

# 2. Create S3 Bucket
echo "[2/8] Creating S3 bucket s3://${BUCKET_NAME}..."
if [ "${REGION}" = "us-east-1" ]; then
  aws s3api create-bucket --bucket "${BUCKET_NAME}" --region "${REGION}"
else
  aws s3api create-bucket \
    --bucket "${BUCKET_NAME}" \
    --region "${REGION}" \
    --create-bucket-configuration LocationConstraint="${REGION}"
fi

# 3. Configure Block Public Access (all 4 enabled)
echo "[3/8] Enabling S3 Block Public Access..."
aws s3api put-public-access-block \
  --bucket "${BUCKET_NAME}" \
  --public-access-block-configuration "file://${POLICIES_DIR}/public_access_block.json"

# 4. Enable Versioning
echo "[4/8] Enabling S3 Versioning..."
aws s3api put-bucket-versioning \
  --bucket "${BUCKET_NAME}" \
  --versioning-configuration "file://${POLICIES_DIR}/versioning_config.json"

# 5. Enable Default SSE-KMS Encryption with Bucket Key
echo "[5/8] Configuring default SSE-KMS encryption..."
render_policy "${POLICIES_DIR}/encryption_config.json" "${TMP_DIR}/encryption_config.json"
aws s3api put-bucket-encryption \
  --bucket "${BUCKET_NAME}" \
  --server-side-encryption-configuration "file://${TMP_DIR}/encryption_config.json"

# 6. Create Zone Folder Prefixes (raw, quarantine, curated, logs, scripts)
echo "[6/8] Creating S3 zone prefixes..."
PREFIXES=(
  "raw/batch/orders/"
  "raw/batch/payments/"
  "raw/batch/customers/"
  "raw/batch/inventory/"
  "raw/streaming/events/"
  "raw/ledger/"
  "quarantine/invalid_records/"
  "quarantine/duplicates/"
  "quarantine/schema_mismatch/"
  "quarantine/ingestion_errors/"
  "curated/orders/"
  "curated/payments/"
  "curated/customers_masked/"
  "curated/inventory/"
  "curated/quality_reports/"
  "curated/athena_results/"
  "logs/s3_access_logs/"
  "logs/cloudtrail/"
  "scripts/glue/"
  "scripts/ingestion/"
)
for prefix in "${PREFIXES[@]}"; do
  aws s3api put-object \
    --bucket "${BUCKET_NAME}" \
    --key "${prefix}" \
    --server-side-encryption aws:kms \
    --ssekms-key-id "${KMS_KEY_ID}" >/dev/null
done

# 7. Create Least-Privilege IAM Roles & Inline Policies
echo "[7/8] Creating IAM roles and least-privilege policies..."
create_role_with_policy() {
  local role_name="$1"
  local trust_file="$2"
  local policy_file="$3"
  local policy_name="${role_name}-policy"

  render_policy "${trust_file}" "${TMP_DIR}/${role_name}-trust.json"
  render_policy "${policy_file}" "${TMP_DIR}/${policy_name}.json"

  aws iam create-role \
    --role-name "${role_name}" \
    --assume-role-policy-document "file://${TMP_DIR}/${role_name}-trust.json" \
    --description "HCL7 Data Lake role: ${role_name}" >/dev/null

  aws iam put-role-policy \
    --role-name "${role_name}" \
    --policy-name "${policy_name}" \
    --policy-document "file://${TMP_DIR}/${policy_name}.json"
}

create_role_with_policy "hcl7-role-ingestion-member2" \
  "${POLICIES_DIR}/trust_policy_ec2_ingestion.json" \
  "${POLICIES_DIR}/iam_policy_member2_ingestion.json"

create_role_with_policy "hcl7-role-pyspark-glue-member3" \
  "${POLICIES_DIR}/trust_policy_glue.json" \
  "${POLICIES_DIR}/iam_policy_member3_pyspark_glue.json"

create_role_with_policy "hcl7-role-analytics-athena-member4" \
  "${POLICIES_DIR}/trust_policy_athena_analytics.json" \
  "${POLICIES_DIR}/iam_policy_member4_analytics_athena.json"

# 8. Apply Hardened Bucket Policy, KMS Policy, and Lifecycle Rules
echo "[8/8] Applying bucket policy, KMS key policy, server access logging, and lifecycle rules..."
render_policy "${POLICIES_DIR}/bucket_policy.json" "${TMP_DIR}/bucket_policy.json"
aws s3api put-bucket-policy \
  --bucket "${BUCKET_NAME}" \
  --policy "file://${TMP_DIR}/bucket_policy.json"

render_policy "${POLICIES_DIR}/kms_key_policy.json" "${TMP_DIR}/kms_key_policy.json"
aws kms put-key-policy \
  --region "${REGION}" \
  --key-id "${KMS_KEY_ID}" \
  --policy-name default \
  --policy "file://${TMP_DIR}/kms_key_policy.json"

aws s3api put-bucket-lifecycle-configuration \
  --bucket "${BUCKET_NAME}" \
  --lifecycle-configuration "file://${POLICIES_DIR}/lifecycle_rules.json"

echo "=== Deployment Complete ==="
echo "Bucket : s3://${BUCKET_NAME}"
echo "KMS Key: ${KMS_KEY_ID} (${KMS_ALIAS})"
