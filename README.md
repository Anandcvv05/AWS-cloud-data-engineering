# MetroMart – AWS Serverless Data Lake, Streaming Ingestion and Governance

**Day 07 Cloud Data Engineering Hackathon — Documentation & Architecture Submission**

> **Status Notice:** This submission contains **architecture documentation and diagrams only**. No live AWS resources are deployed, no AWS credentials are used, and no application code, Python/SQL scripts, or datasets are included. While the hackathon permits a local simulation when AWS account access is unavailable, this repository intentionally focuses on the complete engineering design and architecture blueprint.

---

## Project Overview

**MetroMart** is a growing omnichannel retailer operating across a website, mobile app, physical stores, and delivery partners. This documentation proposes a **serverless AWS Data Lake architecture** that unifies batch CSV files and real-time JSON event streams inside Amazon S3 (`Raw`, `Quarantine`, and `Curated` zones), processes and validates data using AWS Glue (PySpark), catalogs metadata in the AWS Glue Data Catalog, serves serverless SQL analytics via Amazon Athena, secures data with AWS IAM and AWS KMS, orchestrates runs with AWS Step Functions / Glue Workflows, and monitors health with Amazon CloudWatch.

---

## Documentation & Diagrams

| Deliverable | Link | Description |
| :--- | :--- | :--- |
| **Complete Documentation** | [Hackathon_Project_Documentation.md](documentation/Hackathon_Project_Documentation.md) | Full 20-section engineering documentation covering business problem, architecture, AWS services, ingestion, S3 zones, ETL/DQ, security, monitoring, recovery, analytics, and limitations |
| **System Architecture Diagram** | [MetroMart_System_Architecture.png](diagrams/MetroMart_System_Architecture.png) | Proposed AWS serverless architecture showing sources, batch/streaming ingestion, S3 zones, Glue, Catalog, Athena, IAM/KMS, Step Functions, CloudWatch, and BI outputs |
| **Data Flow Diagram** | [MetroMart_Data_Flow.png](diagrams/MetroMart_Data_Flow.png) | End-to-end flowchart from Data Sources through Ingestion, Validation, Quarantine, Transformation, Deduplication, Curated Storage, Catalog, Athena, and Business Analytics |

---

## Architecture Preview

![MetroMart System Architecture](diagrams/MetroMart_System_Architecture.png)

![MetroMart Data Flow Diagram](diagrams/MetroMart_Data_Flow.png)

---

## Key AWS Services (Proposed Architecture)

- **Ingestion:** Amazon Kinesis Data Streams (real-time JSON) & S3 Landing (batch CSV)
- **Storage:** Amazon S3 Data Lake (`Raw`, `Quarantine`, `Curated` zones)
- **Processing & Catalog:** AWS Glue (PySpark ETL) & AWS Glue Data Catalog
- **Analytics:** Amazon Athena + Business Reports & Analytics
- **Orchestration & Monitoring:** AWS Step Functions / Glue Workflows & Amazon CloudWatch
- **Security & Governance:** AWS IAM (least-privilege RBAC) & AWS KMS (encryption)
