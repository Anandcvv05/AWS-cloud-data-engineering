"""
HCL7 - Member 1 (Tanya): Sensitive Customer Email Masking Reference Utility
==========================================================================
Pure Python (standard library only) reference implementation of the approved
email masking & tokenization rules documented in docs/EMAIL_MASKING_DESIGN.md.

Intended for reuse by:
  - Member 2 (Anand): Ingestion validation & logging (never log raw emails)
  - Member 3 (Lokeshwar): PySpark curated/customers_masked transformation
"""

from __future__ import annotations

import hashlib
import os
import re
from typing import Optional

EMAIL_PATTERN = re.compile(r"^[^@\s]+@[^@\s]+\.[^@\s]+$")


def mask_email_partial(email: Optional[str]) -> str:
    """
    Human-readable partial mask for curated analytics tables.

    Rules:
      - Missing or invalid email -> "***INVALID***"
      - Local part length == 1  -> "*@domain"
      - Local part length == 2  -> "a*@domain"
      - Local part length >= 3  -> "<first>***<last>@domain" (lowercase domain)

    Examples:
      "tanya.singh@example.com" -> "t***h@example.com"
      "ab@company.org"          -> "a*@company.org"
      "x@domain.in"             -> "*@domain.in"
    """
    if not email or not isinstance(email, str):
        return "***INVALID***"

    cleaned = email.strip()
    if not EMAIL_PATTERN.match(cleaned):
        return "***INVALID***"

    local, domain = cleaned.split("@", 1)
    domain_lower = domain.lower()

    if len(local) == 1:
        masked_local = "*"
    elif len(local) == 2:
        masked_local = f"{local[0]}*"
    else:
        masked_local = f"{local[0]}***{local[-1]}"

    return f"{masked_local}@{domain_lower}"


def tokenize_email_sha256(email: Optional[str], salt: Optional[str] = None) -> str:
    """
    Deterministic salted SHA-256 token for privacy-preserving joins & dedup.

    The salt must come from AWS Secrets Manager / KMS in production,
    never hardcoded in source code or committed to Git.
    """
    if not email or not isinstance(email, str):
        return ""

    cleaned = email.strip().lower()
    if not EMAIL_PATTERN.match(cleaned):
        return ""

    effective_salt = salt if salt is not None else os.environ.get("HCL7_EMAIL_SALT", "")
    if not effective_salt:
        raise ValueError("A non-empty salt is required (pass salt or set HCL7_EMAIL_SALT).")

    payload = f"{effective_salt}:{cleaned}".encode("utf-8")
    return hashlib.sha256(payload).hexdigest()


if __name__ == "__main__":
    demo_salt = "DEMO-ONLY-REPLACE-WITH-SECRETS-MANAGER"
    samples = [
        "tanya.singh@example.com",
        "anand.kumar@gmail.com",
        "ab@company.org",
        "x@domain.in",
        "not-an-email",
        "",
        None,
    ]
    print(f"{'RAW EMAIL':<28} | {'MASKED EMAIL':<22} | TOKEN (first 16 hex)")
    print("-" * 78)
    for raw in samples:
        masked = mask_email_partial(raw)
        token = tokenize_email_sha256(raw, salt=demo_salt) if masked != "***INVALID***" else "-"
        print(f"{str(raw):<28} | {masked:<22} | {token[:16]}")
