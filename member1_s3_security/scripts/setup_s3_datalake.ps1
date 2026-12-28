# ==============================================================================
# HCL7 - Member 1 (Tanya): Local S3 Data Lake Mirror & Policy Validator
# ==============================================================================
# Creates the local mirror of the S3 data lake structure (if missing) and
# validates every JSON configuration and IAM/S3 policy file.
# ==============================================================================

$ErrorActionPreference = "Stop"

$RootDir = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path))
$LakeDir = Join-Path $RootDir "s3-datalake"
$PoliciesDir = Join-Path $RootDir "member1_s3_security\policies"

Write-Host "=== HCL7 Member 1: S3 Data Lake Setup & Policy Validation ===" -ForegroundColor Cyan

# 1. Verify / Create S3 Data Lake prefixes
$RequiredPrefixes = @(
    "raw\batch\orders",
    "raw\batch\payments",
    "raw\batch\customers",
    "raw\batch\inventory",
    "raw\streaming\events",
    "raw\ledger",
    "quarantine\invalid_records",
    "quarantine\duplicates",
    "quarantine\schema_mismatch",
    "quarantine\ingestion_errors",
    "curated\orders",
    "curated\payments",
    "curated\customers_masked",
    "curated\inventory",
    "curated\quality_reports",
    "curated\athena_results",
    "logs\s3_access_logs",
    "logs\cloudtrail",
    "scripts\glue",
    "scripts\ingestion",
    "config"
)

foreach ($prefix in $RequiredPrefixes) {
    $fullPath = Join-Path $LakeDir $prefix
    if (-not (Test-Path $fullPath)) {
        New-Item -ItemType Directory -Force -Path $fullPath | Out-Null
        Write-Host "[CREATED] s3-datalake\$prefix" -ForegroundColor Yellow
    } else {
        Write-Host "[OK]      s3-datalake\$prefix" -ForegroundColor Green
    }
}

# 2. Validate JSON syntax across all policy and config files
$JsonFiles = @()
$JsonFiles += Get-ChildItem -Path $PoliciesDir -Filter "*.json"
$JsonFiles += Get-Item -Path (Join-Path $LakeDir "config\bucket_structure.json")

Write-Host "`n--- Validating $($JsonFiles.Count) JSON Policy & Config Files ---" -ForegroundColor Cyan
$ErrorsFound = 0

foreach ($file in $JsonFiles) {
    try {
        $raw = Get-Content -Path $file.FullName -Raw -Encoding UTF8
        $null = $raw | ConvertFrom-Json
        Write-Host "[VALID]   $($file.Name)" -ForegroundColor Green
    } catch {
        Write-Host "[INVALID] $($file.Name) -> $($_.Exception.Message)" -ForegroundColor Red
        $ErrorsFound++
    }
}

# 3. Verify critical security controls in config files
Write-Host "`n--- Checking Security Baseline Controls ---" -ForegroundColor Cyan

$bpa = Get-Content (Join-Path $PoliciesDir "public_access_block.json") -Raw | ConvertFrom-Json
if ($bpa.BlockPublicAcls -and $bpa.IgnorePublicAcls -and $bpa.BlockPublicPolicy -and $bpa.RestrictPublicBuckets) {
    Write-Host "[PASS] Public Access Block: all 4 controls enabled" -ForegroundColor Green
} else {
    Write-Host "[FAIL] Public Access Block: one or more controls disabled" -ForegroundColor Red
    $ErrorsFound++
}

$ver = Get-Content (Join-Path $PoliciesDir "versioning_config.json") -Raw | ConvertFrom-Json
if ($ver.Status -eq "Enabled") {
    Write-Host "[PASS] S3 Versioning: Enabled" -ForegroundColor Green
} else {
    Write-Host "[FAIL] S3 Versioning: Not Enabled" -ForegroundColor Red
    $ErrorsFound++
}

$enc = Get-Content (Join-Path $PoliciesDir "encryption_config.json") -Raw | ConvertFrom-Json
$sseAlgo = $enc.Rules[0].ApplyServerSideEncryptionByDefault.SSEAlgorithm
if ($sseAlgo -eq "aws:kms" -and $enc.Rules[0].BucketKeyEnabled) {
    Write-Host "[PASS] Default Encryption: SSE-KMS with S3 Bucket Key enabled" -ForegroundColor Green
} else {
    Write-Host "[FAIL] Default Encryption check failed" -ForegroundColor Red
    $ErrorsFound++
}

if ($ErrorsFound -gt 0) {
    Write-Host "`nValidation FAILED with $ErrorsFound error(s)." -ForegroundColor Red
    exit 1
}

Write-Host "`nAll S3 Data Lake zones and security policies passed validation!" -ForegroundColor Cyan
