# MetroMart – AWS Serverless Data Lake, Streaming Ingestion and Governance

**Day 07 Cloud Data Engineering Hackathon — Project Documentation & Architecture Blueprint**

> **Important Status & Scope Disclaimer**
> - **Actual Implementation Status:** **Documentation & Architecture Only.** No AWS resources were provisioned, deployed, configured, or tested live, and no AWS credentials are required.
> - **Local Simulation Note:** The hackathon permits building a local simulation when AWS account access is unavailable; however, per academic/faculty instructions, this submission strictly delivers a complete **architecture design, technical specification, and visual diagrams** with zero executable scripts, pipelines, or datasets.
> - Throughout this document, we clearly distinguish between: **(a) Proposed AWS Cloud Architecture**, **(b) Expected System Behaviour**, and **(c) Actual Implementation Status (Documentation Only)**.

---

## Table of Contents

1. [Project Title](#1-project-title)
2. [Hackathon Problem Statement](#2-hackathon-problem-statement)
3. [Introduction to the MetroMart Business Scenario](#3-introduction-to-the-metromart-business-scenario)
4. [Business Problems and Challenges](#4-business-problems-and-challenges)
5. [Project Objectives](#5-project-objectives)
6. [Proposed System Architecture](#6-proposed-system-architecture)
7. [Explanation of Each Architecture Component](#7-explanation-of-each-architecture-component)
8. [AWS Services Used and Their Responsibilities](#8-aws-services-used-and-their-responsibilities)
9. [End-to-End Data Flow Explanation](#9-end-to-end-data-flow-explanation)
10. [Batch Data Ingestion](#10-batch-data-ingestion)
11. [Streaming Data Ingestion](#11-streaming-data-ingestion)
12. [Amazon S3 Data Lake Zones](#12-amazon-s3-data-lake-zones)
13. [Data Transformation and Data Quality](#13-data-transformation-and-data-quality)
14. [Data Security and Governance](#14-data-security-and-governance)
15. [Monitoring and Failure Recovery](#15-monitoring-and-failure-recovery)
16. [Analytics and Business Use Cases](#16-analytics-and-business-use-cases)
17. [Expected Project Outcomes](#17-expected-project-outcomes)
18. [Advantages of the Proposed Architecture](#18-advantages-of-the-proposed-architecture)
19. [Limitations and Assumptions](#19-limitations-and-assumptions)
20. [Conclusion](#20-conclusion)

---

## 1. Project Title

**MetroMart – AWS Serverless Data Lake, Streaming Ingestion and Governance**

| Project Attribute | Details |
| :--- | :--- |
| **Event** | Day 07 Cloud Data Engineering Hackathon |
| **Domain** | Omnichannel Retail & E-Commerce Data Engineering |
| **Submission Type** | Documentation & Architecture Design Only (No Live Deployment) |
| **Target Cloud Platform (Proposed)** | Amazon Web Services (AWS) Serverless Data Ecosystem |
| **Primary Deliverables** | `README.md`, `Hackathon_Project_Documentation.md`, `MetroMart_System_Architecture.png`, `MetroMart_Data_Flow.png` |

---

## 2. Hackathon Problem Statement

Modern retail enterprises generate high-volume operational data from both scheduled backend exports and continuous real-time customer/logistics events. When these sources remain siloed without unified ingestion, validation, security, or monitoring, organizations suffer from unreliable KPIs, duplicate records, slow analytics, privacy exposure, and fragile data pipelines.

The **Day 07 Cloud Data Engineering Hackathon** challenges engineers to design a **serverless, scalable, secure, and governed AWS Data Lake** for **MetroMart** capable of:

- Ingesting **batch CSV files** and **real-time JSON streaming events** into a unified data lake.
- Separating incoming records cleanly across **Raw**, **Quarantine**, and **Curated** Amazon S3 zones.
- Performing **schema validation, cleansing, deduplication, and transformation** using **AWS Glue (PySpark)**.
- Registering metadata in the **AWS Glue Data Catalog** for serverless SQL querying in **Amazon Athena**.
- Enforcing **security, encryption, and least-privilege access** using **AWS IAM** and **AWS KMS**.
- Providing **workflow orchestration, observability, and resilient failure recovery** via **AWS Step Functions (or Glue Workflows)** and **Amazon CloudWatch**.

*(Note: While the hackathon permits a local simulation when AWS account access is unavailable, this submission intentionally presents the architecture and documentation only.)*

---

## 3. Introduction to the MetroMart Business Scenario

**MetroMart** is a fast-growing omnichannel retail company serving customers across digital and physical touchpoints:

| Source Channel | Data Characteristics | Typical Delivery Mode |
| :--- | :--- | :--- |
| **Website** | Online orders, cart activity, page views, payment confirmations | Real-time JSON streams + daily/hourly batch summaries |
| **Mobile App** | In-app purchases, UPI/wallet payments, browsing & abandoned carts | Real-time JSON streams (sometimes delayed on weak networks) |
| **Physical Stores** | Point-of-sale (POS) receipts, store inventory deductions, returns | Scheduled batch CSV exports |
| **Delivery Partners** | Dispatch scans, transit milestones, delivery delays, failed attempts | Mixed batch CSV manifests + streaming status updates |

To support executive leadership, finance, supply chain, and operations teams with a single trustworthy source of truth, MetroMart requires an elastic, low-maintenance data platform that unifies these four data sources without requiring dedicated server administration.

---

## 4. Business Problems and Challenges

| Problem Area | Current-State Symptom | Business Impact |
| :--- | :--- | :--- |
| **Disconnected Data Silos** | Batch exports from stores and streaming events from web/mobile live in separate systems | Delayed cross-channel reporting; manual spreadsheet merging |
| **Poor Data Quality** | Missing order/customer IDs, malformed timestamps, negative quantities or prices, excessive discounts, and unknown status values | Inaccurate revenue KPIs and reduced trust in analytics |
| **Duplicates & Late Arrivals** | Retry mechanisms send duplicate records; mobile/delivery updates arrive hours or days late | Double-counted sales and stale SLA/inventory tracking |
| **Fragile Processing** | A single corrupt batch file can crash an entire reporting pipeline | Missed daily reporting deadlines and heavy manual rework |
| **Security & PII Risks** | Customer identifiers and emails sit in loosely controlled flat files without encryption or audit trails | Data privacy compliance exposure and unauthorized access risk |
| **Operational Blind Spots** | No centralized monitoring, alerting, or automated recovery when jobs fail | Slow incident detection and silent data loss |

---

## 5. Project Objectives

| ID | Objective | How the Proposed Architecture Achieves It |
| :---: | :--- | :--- |
| **O1** | Unify batch and streaming retail data | Dual-track ingestion (S3 CSV batch + Kinesis JSON stream) landing into one S3 Data Lake |
| **O2** | Prevent corrupt data from polluting reports | Dedicated **Quarantine Zone** capturing invalid rows with error reasons |
| **O3** | Deliver clean, deduplicated analytics tables | **AWS Glue (PySpark)** transforms validated data into partitioned Parquet |
| **O4** | Enable serverless, low-cost SQL analytics | **Glue Data Catalog + Amazon Athena** query Parquet directly in S3 |
| **O5** | Protect sensitive data & enforce least privilege | **AWS IAM** role-based access control + **AWS KMS** encryption |
| **O6** | Ensure reliable operations & recovery | **Step Functions / Glue Workflows** retries + **CloudWatch** logs/alarms |
| **O7** | Keep architecture cost-efficient & elastic | Serverless pay-per-use services with zero idle cluster overhead |

---

## 6. Proposed System Architecture

*(Status: **Proposed AWS Cloud Architecture** — conceptual blueprint, not deployed on live AWS.)*

![MetroMart System Architecture](../diagrams/MetroMart_System_Architecture.png)

*Diagram file: [`diagrams/MetroMart_System_Architecture.png`](../diagrams/MetroMart_System_Architecture.png)*

### Architectural View (Mermaid Overview)

```mermaid
flowchart LR
    subgraph SRC["MetroMart Data Sources"]
        S1["Website"]
        S2["Mobile App"]
        S3["Physical Stores"]
        S4["Delivery Partners"]
    end

    subgraph ING["Ingestion Layer"]
        B["Batch Ingestion (CSV Files)"]
        K["Streaming Ingestion (JSON + Kinesis)"]
    end

    subgraph LAKE["Amazon S3 Data Lake"]
        R["Raw Zone"]
        Q["Quarantine Zone"]
        C["Curated Zone (Parquet)"]
    end

    subgraph PROC["Processing & Catalog"]
        G["AWS Glue (PySpark ETL)"]
        CAT["Glue Data Catalog"]
    end

    subgraph ANA["Query & Analytics"]
        A["Amazon Athena"]
        BI["Business Reports & Analytics"]
    end

    SRC --> B --> R
    SRC --> K --> R
    R --> G
    G -->|"Invalid Data"| Q
    G -->|"Valid Clean Data"| C
    G --> CAT
    C --> A
    CAT -.->|"Schema & Partitions"| A
    A --> BI
```

---

## 7. Explanation of Each Architecture Component

1. **MetroMart Data Sources:** Four operational origins—**Website**, **Mobile App**, **Physical Stores**, and **Delivery Partners**—producing customer orders, payments, inventory movements, customer master updates, and delivery tracking events.
2. **Batch Ingestion (CSV Files):** Periodic scheduled uploads (e.g., hourly/daily) of structured CSV exports into an Amazon S3 landing prefix with manifest/checksum checks to prevent duplicate file ingestion.
3. **Streaming Ingestion (JSON Events + Amazon Kinesis):** Continuous ingestion of real-time JSON event payloads through **Amazon Kinesis Data Streams**, partitioned across shards by entity ID (`order_id` or `product_id`) for ordered, durable intake.
4. **Amazon S3 Data Lake (Raw, Quarantine, Curated Zones):** Centralized, versioned object storage separating untouched source records (**Raw**), rejected defective records (**Quarantine**), and cleansed, columnar Parquet tables (**Curated**).
5. **AWS Glue & PySpark Processing:** Serverless distributed ETL engine that validates schemas, rejects corrupt records, removes duplicates, handles late-arriving events, joins datasets, protects PII, and writes date-partitioned Apache Parquet files.
6. **AWS Glue Data Catalog:** Unified metadata registry storing database names, table definitions, column data types, partition locations, schema versions, and PII classification tags.
7. **Amazon Athena:** Serverless interactive SQL engine enabling analysts and dashboards to query Curated Parquet data directly in S3 without managing database servers.
8. **Business Reports & Analytics:** Final decision-support outputs (executive KPIs, channel performance, payment reconciliation, delivery SLA tracking, and data quality reports).
9. **AWS Step Functions / Glue Workflows (Orchestration):** Coordinates execution order, conditional branching, retry policies with exponential backoff, and failure recovery notifications.
10. **Amazon CloudWatch (Monitoring):** Collects structured logs, custom data quality metrics, ingestion lag indicators, and triggers alarms on threshold breaches.
11. **AWS IAM & AWS KMS (Security & Encryption):** Enforces least-privilege role-based access control (IAM) and customer-managed key encryption at rest and for sensitive PII fields (KMS).

---

## 8. AWS Services Used and Their Responsibilities

*(Status: **Proposed AWS Services** — documented for architecture design; none are deployed live.)*

| AWS Service | Category | Primary Responsibility | Expected System Behaviour | Actual Status |
| :--- | :--- | :--- | :--- | :--- |
| **Amazon S3** | Storage | Hosts the Data Lake (`Raw`, `Quarantine`, `Curated` zones) & Athena query outputs | Durable, versioned, lifecycle-tiered object storage with prefix isolation | Design Only |
| **Amazon Kinesis Data Streams** | Streaming Ingestion | Receives real-time JSON events across ordered shards with retention buffer | Buffers peak traffic, preserves per-key order, enables replay via checkpoints | Design Only |
| **AWS Glue (PySpark ETL)** | Data Processing | Executes serverless Spark jobs for validation, cleansing, deduplication, enrichment & Parquet output | Scales DPUs automatically; processes only new files via Job Bookmarks | Design Only |
| **AWS Glue Data Catalog** | Metadata Management | Central schema repository for tables, columns, partitions, versions & sensitivity tags | Allows instant SQL discovery across Athena and Glue without duplicating data | Design Only |
| **Amazon Athena** | Serverless SQL | Runs ANSI SQL directly on Curated S3 Parquet files | Scans only required columns and partitions (`year/month/day`) to lower cost | Design Only |
| **AWS Step Functions / Glue Workflows** | Orchestration | Manages end-to-end dependencies, retries, backoff, and error-handling branches | Automatically retries transient faults and isolates non-retryable failures | Design Only |
| **Amazon CloudWatch** | Monitoring | Aggregates logs, data quality metrics, latency stats, dashboards & threshold alarms | Notifies operations quickly if quarantine rates, lag, or failures spike | Design Only |
| **AWS IAM** | Security / Access | Enforces least-privilege RBAC for service roles and human personas | Grants only required actions per S3 prefix/table; denies unauthorized access | Design Only |
| **AWS KMS** | Encryption | Manages Customer-Managed Keys (CMKs) for SSE-KMS & column-level PII protection | Encrypts data at rest and logs every decrypt request for compliance audits | Design Only |

### How the Services Communicate (Expected Interaction Flow)

- **Ingestion → Storage:** S3 Event Notifications / EventBridge trigger orchestration on batch CSV drops; Kinesis consumers write micro-batched JSON events to S3 Raw after checkpointing.
- **Orchestration → Processing:** Step Functions (or Glue Workflows) launches AWS Glue PySpark jobs using least-privilege IAM execution roles.
- **Processing → Storage & Catalog:** Glue reads Raw objects, decrypts/encrypts via KMS as authorized, writes invalid rows to Quarantine and clean Parquet to Curated, and registers schemas/partitions in Glue Data Catalog.
- **Catalog & Storage → Analytics:** Amazon Athena fetches metadata from Glue Data Catalog and scans only relevant S3 Curated Parquet partitions to serve business reports.
- **All Services → Monitoring & Security:** Every AWS service emits structured logs/metrics to CloudWatch and obeys IAM permissions and KMS key policies.

---

## 9. End-to-End Data Flow Explanation

*(Status: **Expected System Behaviour** — visual workflow of the proposed design.)*

![MetroMart Data Flow Diagram](../diagrams/MetroMart_Data_Flow.png)

*Diagram file: [`diagrams/MetroMart_Data_Flow.png`](../diagrams/MetroMart_Data_Flow.png)*

### Step-by-Step Journey of Data

1. **Data Sources:** Website, Mobile App, Physical Stores, and Delivery Partners emit operational records (orders, payments, inventory updates, customer updates, and delivery milestones).
2. **Data Ingestion:** Scheduled CSV files enter via Batch Ingestion; continuous JSON events enter via Amazon Kinesis Data Streams.
3. **Raw Data Storage:** Both streams land untouched inside the **S3 Raw Zone**, tagged with `ingest_time` and `batch_id` (or stream sequence ID) for auditability and replay.
4. **Data Validation:** AWS Glue checks schema structure, required headers, primary/foreign key presence, timestamp formats, numeric ranges, and approved domain values.
5. **Invalid Data to Quarantine:** Any malformed, incomplete, or rule-violating record is routed straight to the **S3 Quarantine Zone** with an error code and reason—never silently dropped.
6. **Valid Data Transformation:** Valid records are standardized (UTC timestamps, trimmed text, strict types), enriched with business calculations (e.g., net revenue), joined across entities, and protected with KMS PII encryption.
7. **Deduplication:** Window-based deduplication removes duplicate batch/stream records (keeping the latest authoritative record per unique ID) and merges valid late-arriving stream events into their event-date partition.
8. **Curated Data Storage:** Cleansed, deduplicated records are saved in the **S3 Curated Zone** as Snappy-compressed **Apache Parquet** partitioned by `year/month/day`.
9. **Data Catalog:** AWS Glue Data Catalog registers updated table schemas, partitions, and PII tags.
10. **Athena Queries:** Analysts and automated reporting jobs execute serverless SQL queries in Amazon Athena directly over Curated Parquet.
11. **Business Analytics:** Final dashboards and KPI reports deliver trusted insights to executives, finance, operations, and supply chain teams.
12. **Supporting Processes (Monitoring & Failure Recovery):** CloudWatch monitors every stage continuously, while Step Functions / Glue Workflows orchestrate retries, checkpoints, quarantine isolation, and safe replays.

---

## 10. Batch Data Ingestion

Scheduled batch ingestion handles periodic exports from backend systems (ERP, POS, payment gateways, and logistics partners).

### Expected Retail Batch Datasets

| Dataset | Typical Source | Format | Core Fields | Cadence |
| :--- | :--- | :--- | :--- | :--- |
| **Orders** | Website / App / Stores | CSV | `order_id`, `customer_id`, `product_id`, `channel`, `order_timestamp`, `quantity`, `unit_price`, `discount`, `order_status` | Hourly / Daily |
| **Payments** | Payment Gateway | CSV | `payment_id`, `order_id`, `payment_timestamp`, `payment_amount`, `payment_status`, `payment_method` | Hourly / Daily |
| **Inventory Events** | Store / Warehouse WMS | CSV | `event_id`, `product_id`, `event_timestamp`, `location_id`, `stock_change`, `event_type` | Hourly |
| **Delivery Events** | Delivery Partners | CSV | `event_id`, `order_id`, `event_timestamp`, `delivery_status`, `location_id` | Hourly |
| **Customer Master** | CRM / Master Data | CSV | `customer_id`, `city`, `customer_segment`, `email` (fictional/masked in non-prod) | Daily Snapshot |

### Key Batch Ingestion Controls (Expected Behaviour)

- **Manifest & Checksum Check:** Validates file completeness and SHA-256 hash before processing so re-delivered identical files are skipped automatically.
- **Header & Encoding Validation:** Checks UTF-8 format and required column presence; corrupt files are quarantined immediately without stopping healthy files.
- **Incremental Bookmarks:** AWS Glue Job Bookmarks track already-processed files so each run handles *only* newly arrived batches.

---

## 11. Streaming Data Ingestion

Real-time streaming ingestion captures continuous operational events as they happen using **Amazon Kinesis Data Streams**.

### Expected Streaming Event Structure (JSON)

| Field | Purpose |
| :--- | :--- |
| `event_id` | Unique event identifier used to detect and remove duplicate deliveries |
| `event_type` | Event category (`order_created`, `payment_processed`, `inventory_updated`, `delivery_status_changed`, `cart_abandoned`, `page_view`) |
| `event_time` | UTC timestamp indicating when the event actually occurred |
| `ingestion_time` | UTC timestamp indicating when the stream platform received the event |
| `payload` | Nested JSON object carrying event-specific details (IDs, channel, quantity, amount, status) |

### Key Streaming Design Features

- **Shards & Partition Keys:** Events are partitioned by high-cardinality keys (`order_id` or `product_id`) across Kinesis shards to preserve ordering per entity while scaling horizontally.
- **Retention & Checkpoints:** A 24-hour to 7-day retention buffer plus saved consumer offsets enables safe replay after downstream interruptions without losing events.
- **Late-Arriving Event Handling:** Events whose lag (`ingestion_time - event_time`) exceeds the normal threshold (e.g., > 1 hour due to offline mobile devices or partner delays) are tagged `is_late_arrival = true` and merged into their historical event-date partition rather than dropped.
- **Invalid Event Routing:** Events with missing IDs, broken JSON, invalid timestamps, or unknown `event_type` values are diverted directly to the Quarantine Zone.

---

## 12. Amazon S3 Data Lake Zones

To ensure data reliability, auditability, and performance, the proposed Amazon S3 Data Lake is organized into three primary zones:

| Zone | Purpose | File Format | Mutability | Access Policy |
| :--- | :--- | :--- | :--- | :--- |
| **Raw Zone** | Permanent landing archive of exact original source data for audits and reprocessing | Original CSV / JSON | Immutable (write-once, versioned) | Ingestion & Glue ETL roles only |
| **Quarantine Zone** | Isolated staging area for corrupt, incomplete, or rule-failing records with error details | JSON / JSONL with error envelope | Append-only until fixed & replayed | Data Engineers & Auditors only |
| **Curated Zone** | Cleansed, deduplicated, enriched, analytics-ready datasets serving Athena & BI | **Apache Parquet (Snappy)** | Partition-level atomic updates | Read-only for Analysts; Write for Glue ETL |

### Zone Details

- **Raw Zone (`raw/`):** Acts as the immutable system of record. Partitioned by `ingest_date=YYYY-MM-DD`, enabling full historical replay whenever transformation logic evolves. Cold archives transition automatically to lower-cost S3 storage classes (Standard-IA / Glacier) via lifecycle rules.
- **Quarantine Zone (`quarantine/`):** Eliminates silent data loss. Every rejected record preserves its original payload alongside `error_code`, `error_message`, `pipeline_stage`, `batch_id`, and detection timestamp so root causes can be fixed upstream and safely replayed.
- **Curated Zone (`curated/`):** Optimized for fast, low-cost SQL analytics. Stored in columnar **Parquet** format with **Snappy** compression and partitioned by `year/month/day`, minimizing bytes scanned by Amazon Athena. PII fields (such as customer email) are KMS-encrypted.

---

## 13. Data Transformation and Data Quality

**AWS Glue (PySpark)** executes all cleansing, quality validation, deduplication, enrichment, and formatting before data reaches the Curated Zone.

### Transformation Pipeline Stages

```mermaid
flowchart LR
    A["1. Schema & Type Casting"] --> B["2. Data Quality Validation"]
    B -->|"Invalid"| Q["Quarantine Zone"]
    B -->|"Valid"| C["3. Deduplication & Late Merge"]
    C --> D["4. Joins & Business Enrichment"]
    D --> E["5. KMS PII Encrypt & Parquet Write"]
```

### Core Data Quality Rules (Expected Checks)

| Rule Category | Validation Check | Action on Failure |
| :--- | :--- | :--- |
| **Schema & Format** | Required columns present; strict type casting; valid ISO-8601 UTC timestamps | Quarantine (`DQ_SCHEMA`) |
| **Identifier Integrity** | Primary keys (`order_id`, `payment_id`, `event_id`, `customer_id`) and required foreign keys non-null | Quarantine (`DQ_RULE_NULL_ID`) |
| **Quantity & Pricing** | `quantity > 0`, `unit_price >= 0`, `0 <= discount <= quantity * unit_price` | Quarantine (`DQ_RULE_BAD_VALUE`) |
| **Payments** | `payment_amount > 0` for `completed` payments; no negative monetary amounts | Quarantine (`DQ_RULE_BAD_PAYMENT`) |
| **Inventory & Status** | Non-zero bounded `stock_change`; valid enum values for channels, statuses, and event types | Quarantine (`DQ_RULE_UNKNOWN_DOMAIN`) |
| **Deduplication** | Remove exact duplicate rows and duplicate keys (keep latest authoritative record by timestamp) | Audit sink (`DQ_DUP`) |
| **Late-Arriving Events** | Flag valid stream events arriving > 1 hour after `event_time` | Tag `is_late_arrival = true` & upsert |

### Row Conservation Principle

A healthy pipeline run satisfies the accounting check for every dataset:

\[
\text{Raw Input Records} = \text{Curated Valid Records} + \text{Quarantined Defect Records} + \text{Deduplicated Audit Records}
\]

---

## 14. Data Security and Governance

Security is embedded across every layer using defense-in-depth principles.

### IAM Least-Privilege Access Matrix (Proposed Policy)

| Role | Raw Zone | Quarantine Zone | Curated Zone | Glue Catalog | KMS Decrypt (PII) | CloudWatch Logs |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Admin** | Full (MFA) | Full (MFA) | Full (MFA) | Full | Key Policy Admin | Full |
| **Data Engineer / Glue Role** | Read / Write | Read / Write | Read / Write | Read / Write | Authorized ETL Key | Write / Read |
| **Data Analyst** | **Denied** | **Denied** | Read-Only (masked PII) | Read-Only | **Denied (no raw PII)** | **Denied** |
| **Auditor** | **Denied** | Summary Read-Only | Metadata Read-Only | Read-Only | **Denied** | Read-Only |

### Key Governance Controls

- **Encryption in Transit:** TLS 1.2+ enforced via S3 bucket policy (`aws:SecureTransport`) and encrypted service endpoints.
- **Encryption at Rest (AWS KMS):** All S3 zones, Kinesis streams, Athena query results, and CloudWatch log groups encrypted using Customer-Managed Keys (CMKs) with automatic key rotation.
- **PII Protection:** Customer email addresses and personal identifiers are column-encrypted via KMS; analytics joins use non-reversible salted hashes so analysts never see plaintext PII.
- **Public Access Blocked:** S3 Block Public Access enabled at both account and bucket levels.
- **Auditability & Lineage:** API access, IAM `AccessDenied` events, and KMS decrypt calls are recorded immutably (AWS CloudTrail / S3 access logs), while dataset records carry `batch_id` and `etl_run_id` lineage.

---

## 15. Monitoring and Failure Recovery

### CloudWatch Monitoring & Alerting

All pipeline stages emit structured JSON logs and metrics into **Amazon CloudWatch**:

| Metric | Purpose | Proposed Alert Trigger |
| :--- | :--- | :--- |
| **Kinesis Iterator Age** | Tracks streaming ingestion lag | Alert if lag exceeds 10 minutes |
| **Quarantine Rate (%)** | Flags sudden spikes in corrupt upstream data | Warning > 3%; Critical > 8% |
| **Duplicate Rate (%)** | Detects replay loops or buggy producers | Warning > 3%; Critical > 5% |
| **Job / Workflow Failure Count** | Tracks Glue ETL and Step Functions health | Alert on any failed execution |
| **Row Conservation Variance** | Confirms zero silent data loss | Critical alert if variance != 0 |
| **IAM `AccessDenied` Spikes** | Detects misconfigured roles or unauthorized access | Immediate security alert |

### Failure Recovery Strategy (Expected Behaviour)

| Failure Scenario | Expected Detection | Automated Recovery Action |
| :--- | :--- | :--- |
| **Malformed / Schema-Drift Batch** | Pre-ingest header check or Glue schema validator | Route bad file/rows to **Quarantine**; healthy batches proceed; trigger CloudWatch alert |
| **Duplicate / Replay Ingestion** | File SHA-256 hash check & Glue key deduplication | Skip duplicate file / drop dupe rows into audit sink; zero double-counting |
| **Late-Arriving Stream Events** | Lag calculation (`ingestion_time - event_time > 1h`) | Tag `is_late_arrival = true`; merge into historical event-date partition |
| **Glue Job Failure / Timeout** | Step Functions `Catch` block & exit status | Retry automatically with exponential backoff; send alert/DLQ if retries exhaust |
| **IAM / KMS Access Denial** | `AccessDenied` / `KMSException` trap | **Fail-safe halt** (never bypass security); alert Ops/SecOps; re-run after policy fix |
| **Partial Write / Interrupted Checkpoint** | Staging-prefix commit verification | Discard uncommitted temp files; resume idempotently from last valid checkpoint |

---

## 16. Analytics and Business Use Cases

Once cleansed Parquet tables are cataloged in **AWS Glue Data Catalog**, **Amazon Athena** serves serverless SQL analytics for multiple business teams:

| Business Team | Key Use Cases & KPIs |
| :--- | :--- |
| **Executive Leadership** | Daily/monthly net revenue, order volume, average order value (AOV), growth by city & sales channel |
| **Finance & Reconciliation** | Order-to-payment matching, failed payment rates, refund/partial-refund ratios, discount leakage |
| **Supply Chain & Inventory** | Stock-out alerts across stores/warehouses, restock effectiveness, damage write-off trends |
| **Delivery & Logistics** | Delivery SLA compliance, average delivery delay by partner/hub, failed-delivery hotspots |
| **Marketing & CRM** | Customer segment revenue contribution, repeat purchase trends, cart abandonment analysis (PII masked) |
| **Data Governance & Ops** | Daily quarantine rate by source, duplicate volume, streaming lag, and pipeline SLA adherence |

**Cost Optimization for Analytics:** Partition pruning (`year/month/day`), columnar Parquet reads, and Athena Workgroup bytes-scanned limits prevent unexpectedly large query scans.

---

## 17. Expected Project Outcomes

*(Status: **Expected Outcomes** of the proposed architecture if implemented — not measured live benchmarks.)*

- A unified serverless data lake bringing together Website, Mobile App, Physical Store, and Delivery Partner data.
- Clear physical and logical separation between **Raw**, **Quarantine**, and **Curated** data in Amazon S3.
- Automated detection and isolation of invalid records with zero silent data loss.
- Deduplicated, analytics-ready Parquet tables discoverable via AWS Glue Data Catalog.
- Fast, pay-per-query SQL analytics through Amazon Athena powering business reports.
- Strong security posture with least-privilege IAM roles, KMS encryption, and masked PII.
- Predictable resilience through Step Functions retries, CloudWatch alerting, and idempotent replays.

---

## 18. Advantages of the Proposed Architecture

- **Serverless & Low Maintenance:** No servers, virtual machines, or Hadoop clusters to patch or keep running 24/7.
- **Elastic Scalability:** Independently scales storage (S3), ingestion (Kinesis), processing (Glue), and SQL compute (Athena) during peak retail sales events.
- **Cost Efficiency:** Pay-per-use billing combined with Snappy Parquet compression, lifecycle tiering, job bookmarks, and partition pruning.
- **Open Formats & Zero Lock-In:** Storing Apache Parquet in S3 keeps data portable across Spark, Athena/Trino, DuckDB, and ML tools.
- **Data Trust & Auditability:** Immutable Raw archives plus Quarantine envelopes make every KPI auditable and every defect diagnosable.
- **Built-In Governance:** Centralized cataloging, IAM access boundaries, KMS encryption, and CloudWatch monitoring operate consistently across the pipeline.

---

## 19. Limitations and Assumptions

### Explicit Limitations

1. **Documentation & Architecture Only:** No live AWS infrastructure was created, deployed, billed, or executed; no Python/SQL pipeline code or synthetic datasets are included in this submission.
2. **Conceptual Targets, Not Measured Benchmarks:** Shard sizing, alert thresholds, and retention windows are standard engineering design defaults rather than load-tested production metrics.
3. **Single-Region Baseline:** The proposed design targets a single primary AWS region for simplicity; multi-region disaster recovery would be added for high-availability production deployments.
4. **Compliance Disclaimer:** Security controls align conceptually with modern privacy regulations, but formal production compliance requires independent security reviews, legal assessment, and operational policies.
5. **Local Simulation Note:** Although the hackathon permits a local simulation when AWS access is unavailable, this repository intentionally omits simulation code per faculty guidance.

### Key Assumptions

- Batch CSV files follow agreed UTF-8 schemas and arrive with integrity manifests/checksums.
- Streaming JSON events follow the defined envelope format and carry UTC timestamps.
- Late-arriving events generally fall within a 7-day merge window; older events require manual exception review.
- Non-production/testing environments strictly use fictional synthetic data (no real customer PII).

---

## 20. Conclusion

The proposed **MetroMart – AWS Serverless Data Lake, Streaming Ingestion and Governance** architecture solves the core challenges of modern omnichannel retail data engineering. By combining **Amazon S3** medallion zones (`Raw`, `Quarantine`, `Curated`), **Amazon Kinesis Data Streams**, **AWS Glue (PySpark)**, **AWS Glue Data Catalog**, **Amazon Athena**, **AWS Step Functions / Glue Workflows**, **Amazon CloudWatch**, **AWS IAM**, and **AWS KMS**, MetroMart gains a scalable, secure, cost-effective, and resilient foundation for trusted analytics.

While delivered intentionally as a **documentation and architecture blueprint** (with zero live AWS deployment claimed), the design provides a clear, production-ready roadmap that can be implemented on AWS—or prototyped via open-source local equivalents—without structural redesign.
