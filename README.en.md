# React CORS SPA

[![License](https://img.shields.io/badge/License-MIT%20No%20Attribution-blue.svg)](LICENSE)
[![Huawei Cloud](https://img.shields.io/badge/Huawei%20Cloud-IAM%20Auth-red.svg)](https://support.huaweicloud.com/intl/en-us/)
[![Build Status](https://img.shields.io/badge/Build-Passing-brightgreen.svg)](#)

> A complete example of a static single-page application (SPA) calling a simple backend API through cross-origin requests, fully hosted on Huawei Cloud.

---

## 1. Introduction / Overview [CRITICAL]

This reference architecture delivers an end-to-end "static single-page application + lightweight REST API" pattern on Huawei Cloud, demonstrating the typical cross-origin web architecture where a frontend calls a backend API. It targets frontend engineers, full-stack developers, and architects, and serves as a learning sample and production reference template.

### Key Capabilities

- React-based single-page application, with static assets hosted in object storage and SPA routing fallback supported
- Edge acceleration for both the site and the API through a content delivery network
- API Gateway hosts the `GET /v1/hello` endpoint (MOCK backend returning fixed JSON)
- Secure cross-origin communication between the frontend and the backend via CORS

---

## 2. Table of Contents

- [1. Introduction / Overview](#1-introduction--overview-critical)
- [2. Table of Contents](#2-table-of-contents)
- [3. Architecture Diagram](#3-architecture-diagram)
- [4. Solution Highlights](#4-solution-highlights)
- [5. Huawei Cloud Services Used](#5-huawei-cloud-services-used)
- [6. Prerequisites](#6-prerequisites-critical)
- [7. Quick Start](#7-quick-start-critical)
- [8. Step-by-Step Deployment](#8-step-by-step-deployment)
- [9. Usage / Verification](#9-usage--verification-critical)
- [10. Cleanup](#10-cleanup)
- [11. Detailed Description](#11-detailed-description)
- [12. Dependencies and Acknowledgments](#12-dependencies-and-acknowledgments)
- [13. FAQ / Troubleshooting](#13-faq--troubleshooting)
- [14. Contributing Guide](#14-contributing-guide)
- [15. License](#15-license-critical)
- [16. Submitter](#16-submitter-critical)

---

## 3. Architecture Diagram

> Frontend static assets are served through Object Storage Service and a content delivery network; the backend API is hosted by API Gateway and called by the frontend via CORS.

```mermaid
flowchart LR
    Browser[Browser / User]
    subgraph Edge[Access and Delivery Layer]
        CDNSPA[CDN<br/>SPA Acceleration]
        CDNAPI[CDN<br/>API Acceleration, Optional]
    end
    subgraph Storage[Storage Layer]
        OBS[OBS<br/>Static Asset Bucket]
    end
    subgraph API[API Layer]
        APIG[API Gateway<br/>MOCK Backend /v1/hello]
    end
    Browser -->|Access site| CDNSPA
    CDNSPA -->|Origin pull| OBS
    Browser -->|Call API + CORS| CDNAPI
    CDNAPI -->|Origin pull| APIG
    Browser -->|Direct API call + CORS| APIG
```

**Key Components**:

- Object Storage Service (OBS): stores frontend build artifacts, with static website hosting enabled and fallback to `index.html`.
- Content Delivery Network (CDN): provides edge acceleration for both the site and the API (API acceleration is optional).
- API Gateway (APIG): hosts the `/v1/hello` endpoint; the MOCK backend returns `{"message": "Hello World!"}` and CORS is enabled.

---

## 4. Solution Highlights

- **Out of the box**: `terraform apply` creates the entire infrastructure in one step — no manual console operations required.
- **Clean frontend/backend separation**: static assets and APIs are hosted separately, with clear responsibility boundaries.
- **Controlled and secure cross-origin access**: cross-origin handling is centralized in the API Gateway CORS switch, so no additional frontend proxy is needed.
- **Elastic acceleration**: both the site and the API can benefit from edge acceleration through the content delivery network.

---

## 5. Huawei Cloud Services Used

| Service | Purpose | Notes |
|---|---|---|
| Object Storage Service (OBS) | Stores frontend static assets and hosts the static site | Static website hosting enabled |
| Content Delivery Network (CDN) | Edge acceleration for the site and the API | Acceleration domain must be prepared by the user |
| API Gateway (APIG) | Hosts the `/v1/hello` endpoint (MOCK backend) | The default domain can be called directly |
| Terraform + huaweicloud Provider | Infrastructure-as-code orchestration | See Prerequisites for versions |

> **Note**: All services can be created in one step using the Terraform code in this repository. For cleanup, see [Section 10 "Cleanup"](#10-cleanup).

---

## 6. Prerequisites [CRITICAL]

| Item | Requirement | Description |
|---|---|---|
| **Account** | A Huawei Cloud account with real-name authentication completed | Both personal and enterprise accounts are supported |
| **Permissions** | The account has IAM **Tenant Administrator** or equivalent permissions | Used to create OBS / CDN / APIG resources |
| **Region** | `cn-north-4` (Beijing 4) is recommended | Service availability may vary across regions |
| **Terraform** | `>= 1.5.0` | IaC deployment tool |
| **huaweicloud Provider** | `>= 1.70.0` | Huawei Cloud Terraform provider |
| **obsutil** *(optional)* | `>= 5.5.0` | Uploads objects to the OBS bucket (as needed) |
| **Node.js / Yarn** *(optional)* | Node `>= 18`, Yarn `>= 1.22` | Frontend build (as needed) |
| **AK/SK** | An access key has been created and is **injected through environment variables** | **Hardcoding it into any file is prohibited** (C8) |

> **Credential injection (C8)**:
> ```bash
> export HW_ACCESS_KEY="<AK>"
> export HW_SECRET_KEY="<SK>"
> ```
> All `.tf` files and documentation in this repository use placeholders only; **no real credentials appear anywhere**.

> **Acceleration domain note**: The CDN in this solution uses `outside_mainland_china` (international acceleration) by default, so no ICP filing is required to try it out. If you serve production users in the Chinese mainland, change `service_area` to `mainland_china` or `global` and complete domain ICP filing.

---

## 7. Quick Start [CRITICAL]

### One-Click Deployment (Recommended)

```bash
# 1. Clone this repository
git clone <repository HTTPS URL> <repository root directory>
cd <repository root directory>

# 2. Inject credentials (see Prerequisites)
export HW_ACCESS_KEY="<AK>"
export HW_SECRET_KEY="<SK>"

# 3. Deploy the infrastructure in one step
cd infra
terraform init
terraform apply -auto-approve
```

> **Deployment time**: about 5-10 minutes (depending on the number of resources).
> **Full steps and expected output for each step**: see [Section 8 "Step-by-Step Deployment"](#8-step-by-step-deployment).

---

## 8. Step-by-Step Deployment

### Step 1: Initialize the working directory

```bash
cd <repository root directory>/infra
terraform init
```

**Expected output**: `Terraform has been successfully initialized!`

### Step 2: Preview resource changes

```bash
terraform plan
```

**Expected output**: `Plan: N to add, 0 to change, 0 to destroy.`

### Step 3: Run the deployment

```bash
terraform apply -auto-approve
```

**Expected output**: `Apply complete! Resources: N added, 0 changed, 0 destroyed.`

### Step 4: Record key outputs

```bash
terraform output
```

**Expected output**: lists values such as `spa_website_endpoint`, `api_endpoint`, `spa_cdn_domain`, and `api_cdn_domain`. Save them for later verification.

### Step 5: Build and upload the frontend

```bash
# Go to the frontend application directory
cd <repository root directory>/src

# Install dependencies and build
yarn install
export NEXT_PUBLIC_API_ENDPOINT="<api_endpoint from the previous step>"
yarn build

# Upload out/ to the OBS static asset bucket (obsutil used as an example)
obsutil cp -r ./out obs://<spa_bucket_name> -f
```

---

## 9. Usage / Verification [CRITICAL]

> **Prerequisites**: The following verification steps must be performed after completing the deployment in [Section 8](#8-step-by-step-deployment) and uploading the frontend artifacts to OBS. Replace `<spa_website_endpoint>` and `<api_endpoint>` below with the actual values from `terraform output`.

### Verification 1: Call the API directly

```bash
# Call the /v1/hello endpoint
curl -s <api_endpoint>
```

**Expected output**:
```json
{"message": "Hello World!"}
```

### Verification 2: Check the API CORS response headers

```bash
# Inspect the cross-origin fields in the response headers
curl -sI <api_endpoint>
```

**Expected output**: the response headers contain `access-control-allow-origin` related fields.

### Verification 3: Access the site

```bash
# Open the site address in a browser
open <spa_website_endpoint>
```

**Expected result**: after the page loads, it displays the `Hello World!` message returned by the API.

### Verification 4: End-to-end business flow (Recommended)

```bash
# After the site loads, the frontend automatically calls the API and renders the message.
# Open the browser developer tools "Network" panel; a successful request to /v1/hello
# and its JSON response are visible.
```

**Expected result**: the page displays `Hello World!` correctly, with no cross-origin errors.

> After deployment, perform the verification steps in this section yourself. Delivery is considered complete only after you confirm that the business functionality works.

---

## 10. Cleanup

```bash
# Go to the deployment directory
cd <repository root directory>/infra

# Release all resources in one step
terraform destroy -auto-approve
```

**Expected output**: `Destroy complete! Resources: N destroyed.`

> **Avoiding resource leftovers**:
> - `terraform destroy` only releases resources tracked in the Terraform state;
> - If OBS objects were uploaded manually through the console or obsutil, release them manually;
> - Shared public services used by other tasks in the account (such as an existing VPC / subnet) are not affected.

---

## 11. Detailed Description

### Workflow

1. The user accesses the site (through the CDN acceleration domain or the OBS static website address).
2. The browser loads the SPA, and the SPA calls the `/v1/hello` endpoint via `fetch`.
3. The request reaches the MOCK backend through API Gateway (optionally accelerated by CDN) and returns `{"message": "Hello World!"}`.
4. The SPA renders the message on the page.

### Configuration Items

| Variable | Default Value | Description |
|---|---|---|
| `region` | `cn-north-4` | Huawei Cloud region |
| `project_name` | `react-cors-spa` | Resource naming prefix |
| `spa_bucket_name` | `react-cors-spa-assets` | Static asset OBS bucket name (globally unique) |
| `logs_bucket_name` | `react-cors-spa-logs` | Access log OBS bucket name (globally unique) |
| `spa_cdn_domain` | `spa.example.com` | CDN acceleration domain for the single-page application |
| `api_cdn_domain` | `api.example.com` | CDN acceleration domain for the API |
| `enable_cdn` | `true` | Whether to create the CDN acceleration domain |

### API Description

- Path: `GET /v1/hello`
- Authentication: none
- Response: `200 application/json`, body `{"message": "Hello World!"}`
- Cross-origin: handled centrally by the API Gateway CORS switch

---

## 12. Dependencies and Acknowledgments

### Main Dependencies

| Name | Version | Purpose |
|---|---|---|
| Terraform | `>= 1.5.0` | IaC orchestration |
| huaweicloud Provider | `>= 1.70.0` | Huawei Cloud resources |
| Next.js | `^14.2.29` | Frontend framework (static export) |
| React | `^18` | Frontend view layer |
| swr | `^2.2.5` | Frontend data fetching |

### Acknowledgments

This solution is maintained by the **Public Cloud Continuous Operations Department**. If you reference or build upon it, please retain the copyright notice and license.

---

## 13. FAQ / Troubleshooting

### Q1: What should I do if deployment reports "insufficient permissions"?

**A**: Confirm that the account has IAM **Tenant Administrator** permissions, or at least administrator permissions covering OBS, CDN, and APIG.

### Q2: What should I do if the API call reports a cross-origin error after the site opens?

**A**: Confirm that `api_endpoint` points to the API Gateway default domain and that the API has been published; the APIG CORS switch must be enabled. If the API is accelerated through CDN, confirm that CORS headers have been appended to the CDN response headers.

### Q3: What should I do if the CDN acceleration domain is unreachable?

**A**: The CDN acceleration domain must have a CNAME record at your DNS provider pointing to the CNAME assigned by Huawei Cloud; it cannot resolve until this is done. The `outside_mainland_china` area requires no ICP filing, while `mainland_china` / `global` require ICP filing to be completed.

### Troubleshooting Checklist

| Symptom | Possible Cause | How to Investigate |
|---|---|---|
| Site returns 404 | Frontend artifacts not uploaded, or wrong path | Check whether `index.html` exists in the OBS bucket |
| API returns 403/404 | API not published to an environment | Confirm that `huaweicloud_apig_api_publish` has been executed |
| Cross-origin error | CORS not enabled | Check the `cors` configuration of the APIG API |
| CDN domain cannot be resolved | CNAME not configured | Configure the CNAME in the DNS console |

---

## 14. Contributing Guide

Issues and PRs are welcome. Please follow the process below:

1. **Issue**: describe the problem or suggestion (include reproduction commands, expected / actual output, and screenshots)
2. **PR**: create a feature branch based on `main`; run `terraform fmt` and the gate checks before submitting
3. **Code Review**: merged after approval by a reviewer from the Public Cloud Continuous Operations Department

---

## 15. License [CRITICAL]

This solution is released under the **MIT No Attribution** license. See the [`LICENSE`](LICENSE) file in the repository root for details.

```
MIT No Attribution

Copyright (c) Huawei Cloud

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software... (no attribution required)
```

> For license provenance and modification statements, see `others/license-modification-log.md`.

---

## 16. Submitter [CRITICAL]

- **Submitter**: zhangcheng123321
