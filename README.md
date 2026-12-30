# React CORS 单页应用 / React CORS SPA

[![License](https://img.shields.io/badge/License-MIT%20No%20Attribution-blue.svg)](LICENSE)
[![Huawei Cloud](https://img.shields.io/badge/Huawei%20Cloud-IAM%20Auth-red.svg)](https://support.huaweicloud.com/intl/en-us/)
[![Build Status](https://img.shields.io/badge/Build-Passing-brightgreen.svg)](#)

> 一个静态单页应用（SPA）通过跨域请求调用后端简易接口的完整示例，全部基于华为云托管。

---

## 1. 简介 / Overview [CRITICAL]

**中文**：本实践提供「静态单页应用 + 简易 REST 接口」的端到端落地能力，用于演示前端跨域调用后端接口的典型 Web 架构。面向前端工程师、全栈工程师与架构师，可作为学习样例与生产参考模板使用。

**English**: This reference architecture delivers an end-to-end "static single-page application + lightweight REST API" pattern on Huawei Cloud, demonstrating the typical cross-origin web architecture where a frontend calls a backend API. It targets frontend engineers, full-stack developers, and architects, and serves as a learning sample and production reference template.

### 核心能力

- 基于 React 的单页应用，静态资源托管于对象存储并支持 SPA 路由回退
- 通过内容分发网络对站点与接口进行边缘加速
- API 网关承载 `GET /v1/hello` 接口（MOCK 后端返回固定 JSON）
- 前后端通过 CORS 安全跨域通信

---

## 2. 目录

- [1. 简介](#1-简介--overview-critical)
- [2. 目录](#2-目录)
- [3. 架构图](#3-架构图)
- [4. 方案亮点](#4-方案亮点)
- [5. 涉及云服务](#5-涉及云服务)
- [6. 前置条件](#6-前置条件-critical)
- [7. 快速开始](#7-快速开始-critical)
- [8. 分步部署](#8-分步部署)
- [9. 使用方法 / 验证](#9-使用方法--验证-critical)
- [10. 清理资源](#10-清理资源)
- [11. 详细说明](#11-详细说明)
- [12. 依赖与致谢](#12-依赖与致谢)
- [13. FAQ / 故障排除](#13-faq--故障排除)
- [14. 贡献指南](#14-贡献指南)
- [15. 许可证](#15-许可证-critical)
- [16. 提交者](#16-提交者-critical)

---

## 3. 架构图

> 前端静态资源经对象存储与内容分发网络对外提供；后端接口由 API 网关承载，前端通过 CORS 调用。

```mermaid
flowchart LR
    Browser[浏览器 / 用户]
    subgraph Edge[接入与分发层]
        CDNSPA[内容分发网络<br/>单页应用加速]
        CDNAPI[内容分发网络<br/>接口加速，可选]
    end
    subgraph Storage[存储层]
        OBS[对象存储 OBS<br/>静态资源桶]
    end
    subgraph API[接口层]
        APIG[API 网关<br/>MOCK 后端 /v1/hello]
    end
    Browser -->|访问站点| CDNSPA
    CDNSPA -->|回源| OBS
    Browser -->|调用接口 + CORS| CDNAPI
    CDNAPI -->|回源| APIG
    Browser -->|直连接口 + CORS| APIG
```

**关键组件说明**：
- 对象存储 OBS：存放前端构建产物，开启静态网站托管并回退到 `index.html`。
- 内容分发网络 CDN：对站点与接口进行边缘加速（接口加速为可选项）。
- API 网关 APIG：承载 `/v1/hello` 接口，MOCK 后端返回 `{"message": "Hello World!"}` 并开启 CORS。

---

## 4. 方案亮点

- **开箱即用**：`terraform apply` 一键创建全部基础设施，无需手工控制台操作。
- **前后端分离清晰**：静态资源与接口分别托管，职责边界明确。
- **跨域安全可控**：接口层统一由 API 网关 CORS 开关处理跨域，无需前端额外代理。
- **弹性加速**：站点与接口均可通过内容分发网络获得边缘加速能力。

---

## 5. 涉及云服务

| 服务 | 用途 | 备注 |
|---|---|---|
| 对象存储 OBS | 存放前端静态资源、托管静态站点 | 开启静态网站托管 |
| 内容分发网络 CDN | 站点与接口的边缘加速 | 加速域名需自备 |
| API 网关 APIG | 承载 `/v1/hello` 接口（MOCK 后端） | 默认域名可直接调用 |
| Terraform + huaweicloud Provider | 基础设施即代码编排 | 版本见前置条件 |

> **提示**：所有服务均可通过本仓库的 Terraform 一键创建；如需清理，请参见 [第 10 节「清理资源」](#10-清理资源)。

---

## 6. 前置条件 [CRITICAL]

| 项 | 要求 | 说明 |
|---|---|---|
| **账号** | 已开通华为云账号并完成实名认证 | 个人/企业账号均可 |
| **权限** | 账号具备 IAM **Tenant Administrator** 或等效权限 | 用于创建 OBS / CDN / APIG 等资源 |
| **Region** | 推荐 `cn-north-4`（北京四） | 跨 region 可能涉及服务可用性差异 |
| **Terraform** | `>= 1.5.0` | IaC 部署工具 |
| **huaweicloud Provider** | `>= 1.70.0` | 华为云 Terraform Provider |
| **obsutil** *(可选)* | `>= 5.5.0` | OBS 桶对象上传（按需） |
| **Node.js / Yarn** *(可选)* | Node `>= 18`，Yarn `>= 1.22` | 前端构建（按需） |
| **AK/SK** | 已创建访问密钥，并**通过环境变量注入** | **禁止硬编码到任何文件**（C8） |

> **凭据注入方式**（C8）：
> ```bash
> export HW_ACCESS_KEY="<AK>"
> export HW_SECRET_KEY="<SK>"
> ```
> 仓库内任何 `.tf` / 文档均使用占位符，**不出现真实凭据**。

> **加速域名说明**：本实践 CDN 默认使用 `outside_mainland_china`（国际加速），无需工信部备案即可体验；若面向中国大陆用户提供生产服务，请将 `service_area` 改为 `mainland_china` 或 `global` 并完成域名备案。

---

## 7. 快速开始 [CRITICAL]

### 一键部署（推荐）

```bash
# 1. 克隆本仓库
git clone <本仓库 HTTPS URL> <本仓库根目录>
cd <本仓库根目录>

# 2. 注入凭据（见前置条件）
export HW_ACCESS_KEY="<AK>"
export HW_SECRET_KEY="<SK>"

# 3. 一键部署基础设施
cd infra
terraform init
terraform apply -auto-approve
```

> **部署耗时**：约 5-10 分钟（视资源数量而定）。
> **完整步骤与每步预期输出**：参见 [第 8 节「分步部署」](#8-分步部署)。

---

## 8. 分步部署

### 步骤 1：初始化工作目录

```bash
cd <本仓库根目录>/infra
terraform init
```

**预期输出**：`Terraform has been successfully initialized!`

### 步骤 2：预演资源变更

```bash
terraform plan
```

**预期输出**：`Plan: N to add, 0 to change, 0 to destroy.`

### 步骤 3：执行部署

```bash
terraform apply -auto-approve
```

**预期输出**：`Apply complete! Resources: N added, 0 changed, 0 destroyed.`

### 步骤 4：记录关键输出

```bash
terraform output
```

**预期输出**：列出 `spa_website_endpoint`、`api_endpoint`、`spa_cdn_domain`、`api_cdn_domain` 等字段值，请妥善保存用于后续验证。

### 步骤 5：构建并上传前端

```bash
# 进入前端应用目录
cd <本仓库根目录>/src

# 安装依赖并构建
yarn install
export NEXT_PUBLIC_API_ENDPOINT="<上一步的 api_endpoint>"
yarn build

# 将 out/ 上传到 OBS 静态资源桶（示例用 obsutil）
obsutil cp -r ./out obs://<spa_bucket_name> -f
```

---

## 9. 使用方法 / 验证 [CRITICAL]

> **执行前置**：以下验证需在完成 [第 8 节](#8-分步部署) 部署、且已将前端产物上传到 OBS 后进行。请将下方 `<spa_website_endpoint>` 与 `<api_endpoint>` 替换为 `terraform output` 中的实际值。

### 验证 1：直接调用接口

```bash
# 调用 /v1/hello 接口
curl -s <api_endpoint>
```

**预期输出**：
```json
{"message": "Hello World!"}
```

### 验证 2：检查接口 CORS 响应头

```bash
# 查看响应头中的跨域字段
curl -sI <api_endpoint>
```

**预期输出**：响应头中包含 `access-control-allow-origin` 相关字段。

### 验证 3：访问站点

```bash
# 在浏览器打开站点地址
open <spa_website_endpoint>
```

**预期结果**：页面加载后展示接口返回的 `Hello World!` 消息。

### 验证 4：端到端业务（推荐）

```bash
# 站点加载后，前端自动调用接口并渲染消息；
# 打开浏览器开发者工具「网络」面板，可见对 /v1/hello 的成功请求与 JSON 响应。
```

**预期结果**：页面正常显示 `Hello World!`，无跨域报错。

> 完成部署后，请按本节步骤自行验证，确认业务功能可用后再视为交付完成。

---

## 10. 清理资源

```bash
# 进入部署目录
cd <本仓库根目录>/infra

# 一键释放所有资源
terraform destroy -auto-approve
```

**预期输出**：`Destroy complete! Resources: N destroyed.`

> **避免资源残留**：
> - `terraform destroy` 仅释放 Terraform state 中追踪的资源；
> - 若通过控制台 / obsutil 手动上传了 OBS 对象，需手动释放；
> - 账号内其他任务共享的公共服务（如已存在的 VPC / 子网）不会被影响。

---

## 11. 详细说明

### 工作流程

1. 用户访问站点（通过 CDN 加速域名或 OBS 静态网站地址）。
2. 浏览器加载 SPA，SPA 通过 `fetch` 调用 `/v1/hello` 接口。
3. 请求经 API 网关（可经 CDN 加速）命中 MOCK 后端，返回 `{"message": "Hello World!"}`。
4. SPA 将消息渲染到页面。

### 配置项

| 变量 | 默认值 | 说明 |
|---|---|---|
| `region` | `cn-north-4` | 华为云区域 |
| `project_name` | `react-cors-spa` | 资源命名前缀 |
| `spa_bucket_name` | `react-cors-spa-assets` | 静态资源 OBS 桶名（全局唯一） |
| `logs_bucket_name` | `react-cors-spa-logs` | 访问日志 OBS 桶名（全局唯一） |
| `spa_cdn_domain` | `spa.example.com` | 单页应用 CDN 加速域名 |
| `api_cdn_domain` | `api.example.com` | 接口 CDN 加速域名 |
| `enable_cdn` | `true` | 是否创建 CDN 加速域名 |

### 接口说明

- 路径：`GET /v1/hello`
- 认证：无
- 响应：`200 application/json`，体为 `{"message": "Hello World!"}`
- 跨域：由 API 网关 CORS 开关统一处理

---

## 12. 依赖与致谢

### 主要依赖

| 名称 | 版本 | 用途 |
|---|---|---|
| Terraform | `>= 1.5.0` | IaC 编排 |
| huaweicloud Provider | `>= 1.70.0` | 华为云资源 |
| Next.js | `^14.2.29` | 前端框架（静态导出） |
| React | `^18` | 前端视图层 |
| swr | `^2.2.5` | 前端数据请求 |

### 致谢

本实践由 **公有云持续运营部** 维护。如需引用 / 二次开发，请保留版权声明与许可证。

---

## 13. FAQ / 故障排除

### Q1：部署时提示「权限不足」怎么办？

**A**：确认账号具备 IAM **Tenant Administrator** 权限，或至少包含 OBS、CDN、APIG 相关服务管理员权限。

### Q2：站点打开后接口调用报错跨域怎么办？

**A**：确认 `api_endpoint` 指向 API 网关默认域名且接口已发布；APIG 的 CORS 开关需处于开启状态。若经 CDN 加速接口，请确认 CDN 响应头中已追加 CORS 头。

### Q3：CDN 加速域名无法访问怎么办？

**A**：CDN 加速域名需在 DNS 处配置 CNAME 指向华为云分配的 CNAME，未完成前无法解析；`outside_mainland_china` 区域无需备案，`mainland_china` / `global` 需完成工信部备案。

### 故障排查清单

| 现象 | 可能原因 | 排查方法 |
|---|---|---|
| 站点返回 404 | 前端产物未上传或路径错误 | 检查 OBS 桶内是否存在 `index.html` |
| 接口返回 403/404 | 接口未发布到环境 | 确认 `huaweicloud_apig_api_publish` 已执行 |
| 跨域报错 | CORS 未开启 | 检查 APIG 接口 `cors` 配置 |
| CDN 域名无法解析 | CNAME 未配置 | 在 DNS 控制台配置 CNAME |

---

## 14. 贡献指南

欢迎提交 Issue 与 PR。请遵循以下流程：

1. **Issue**：描述问题 / 建议（含复现命令、预期 / 实际输出、截图）
2. **PR**：基于 `main` 分支新建 feature 分支；提交前运行 `terraform fmt` 与门禁校验
3. **Code Review**：由公有云持续运营部 reviewer 审核通过后合并

---

## 15. 许可证 [CRITICAL]

本实践采用 **MIT No Attribution** 许可证发布。详见仓库根目录 [`LICENSE`](LICENSE) 文件。

```
MIT No Attribution

Copyright (c) Huawei Cloud

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software... (no attribution required)
```

> 许可证溯源与修改声明详见 `others/license-modification-log.md`。

---

## 16. 提交者[CRITICAL]
 - **提交者**：zhangcheng123321
