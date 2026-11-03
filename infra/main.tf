# ============================================================================
# React CORS 单页应用 — 华为云基础设施（Terraform + huaweicloud Provider）
# ----------------------------------------------------------------------------
# 资源映射说明：
#   单页应用静态资源  → OBS 桶（静态网站托管）+ CDN 加速域名（可选生产层）
#   简易 REST API      → APIG 分组 + MOCK 后端 API（/v1/hello 返回固定 JSON）
#   边缘加速 / CORS    → CDN 域名 + APIG CORS
# 凭据通过环境变量 HW_ACCESS_KEY / HW_SECRET_KEY 注入，不在本文件硬编码（C8）
# ============================================================================

terraform {
  required_version = ">= 1.5"

  required_providers {
    huaweicloud = {
      source  = "huaweicloud/huaweicloud"
      version = "~> 1.70"
    }
  }

  backend "local" {}
}

provider "huaweicloud" {
  region = var.region
  # AK/SK 从环境变量读取，不在此硬编码
  # export HW_ACCESS_KEY="<AK>"
  # export HW_SECRET_KEY="<SK>"
}

# ============================================================================
# 网络（为 APIG 专享实例提供 VPC 承载）
# ============================================================================

resource "huaweicloud_vpc" "main" {
  name = "${var.project_name}-vpc"
  cidr = "192.168.0.0/16"
}

resource "huaweicloud_vpc_subnet" "main" {
  name       = "${var.project_name}-subnet"
  vpc_id     = huaweicloud_vpc.main.id
  cidr       = "192.168.1.0/24"
  gateway_ip = "192.168.1.1"
}

resource "huaweicloud_networking_secgroup" "main" {
  name        = "${var.project_name}-sg"
  description = "Security group for ${var.project_name}"
}

resource "huaweicloud_networking_secgroup_rule" "allow_https" {
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = 443
  port_range_max    = 443
  remote_ip_prefix  = "0.0.0.0/0"
  security_group_id = huaweicloud_networking_secgroup.main.id
}

# ============================================================================
# 存储 — OBS 桶
# ============================================================================

# 单页应用静态资源桶（公开读 + 静态网站托管，SPA 路由回退到 index.html）
resource "huaweicloud_obs_bucket" "spa" {
  bucket        = var.spa_bucket_name
  acl           = "public-read"
  force_destroy = true
  versioning    = true

  # 说明：桶级默认加密（SSE）与静态网站托管的匿名访问不兼容——OBS 静态网站
  # 端点无法匿名读取以服务端加密方式存储的对象，因此该桶不开启默认加密。
  # 日志桶为私有读写，仍保留默认加密。

  website {
    index_document = "index.html"
    error_document = "index.html"
  }

  tags = {
    project = var.project_name
    service = "spa-hosting"
  }
}

# 访问日志桶（CDN / 业务日志落地，控制台开启日志推送）
resource "huaweicloud_obs_bucket" "logs" {
  bucket        = var.logs_bucket_name
  acl           = "private"
  force_destroy = true
  versioning    = true

  encryption    = true
  sse_algorithm = "AES256"

  tags = {
    project = var.project_name
    service = "access-logs"
  }
}

# ============================================================================
# API 接入层 — APIG（MOCK 后端返回固定 JSON）
# ============================================================================

# 查询当前区域支持 APIG 专享实例的可用区，并筛选支持 BASIC 版本的可用区
data "huaweicloud_apig_availability_zones" "main" {}

locals {
  apig_availability_zones = [
    for az in data.huaweicloud_apig_availability_zones.main.availability_zones :
    az.code if lookup(az.specs, "BASIC", false)
  ]
}

# APIG 专享实例默认不分配公网入口，需绑定弹性公网 IP 才能被公网调用
resource "huaweicloud_vpc_eip" "apig" {
  name = "${var.project_name}-apig-eip"

  publicip {
    type = "5_bgp"
  }

  bandwidth {
    name        = "${var.project_name}-apig-bandwidth"
    size        = 5
    share_type  = "PER"
    charge_mode = "traffic"
  }
}

resource "huaweicloud_apig_instance" "main" {
  name              = "${var.project_name}-apig"
  edition           = "BASIC"
  vpc_id            = huaweicloud_vpc.main.id
  subnet_id         = huaweicloud_vpc_subnet.main.id
  security_group_id = huaweicloud_networking_secgroup.main.id
  eip_id            = huaweicloud_vpc_eip.apig.id

  # 使用 NLB 型负载均衡：传统 elb 规格的专享实例不支持绑定入口 EIP（APIC.7242），
  # 会导致 API 无法被公网访问
  loadbalancer_provider = "nlb"

  availability_zones = slice(local.apig_availability_zones, 0, min(2, length(local.apig_availability_zones)))

  maintain_begin = "02:00:00"

  tags = {
    project = var.project_name
  }
}

resource "huaweicloud_apig_group" "main" {
  name        = "${var.project_name}-api-group"
  instance_id = huaweicloud_apig_instance.main.id
  description = "API group for ${var.project_name}"
}

resource "huaweicloud_apig_environment" "prod" {
  # APIG 环境名有最小长度要求（不少于 3 个字符），单个 "v1" 会被服务端拒绝
  name        = "prod"
  instance_id = huaweicloud_apig_instance.main.id
  description = "API 发布环境"
}

# /v1/hello — MOCK 后端，返回 {"message": "Hello World!"}
resource "huaweicloud_apig_api" "hello" {
  name             = "hello"
  group_id         = huaweicloud_apig_group.main.id
  instance_id      = huaweicloud_apig_instance.main.id
  type             = "Public"
  request_method   = "GET"
  request_path     = "/v1/hello"
  request_protocol = "HTTPS"
  cors             = true

  mock {
    response    = "{\"message\": \"Hello World!\"}"
    status_code = 200
  }

  tags = [var.project_name]
}

resource "huaweicloud_apig_api_publishment" "hello" {
  instance_id = huaweicloud_apig_instance.main.id
  api_id      = huaweicloud_apig_api.hello.id
  env_id      = huaweicloud_apig_environment.prod.id
}

# ============================================================================
# 边缘加速 — CDN 加速域名（生产推荐；需自备已备案域名并配置 CNAME）
# ============================================================================

resource "huaweicloud_cdn_domain" "spa" {
  count        = var.enable_cdn ? 1 : 0
  name         = var.spa_cdn_domain
  type         = "web"
  service_area = "outside_mainland_china"

  sources {
    origin      = "${huaweicloud_obs_bucket.spa.bucket}.obs.${var.region}.myhuaweicloud.com"
    origin_type = "obs_bucket"
    active      = 1
  }

  configs {
    origin_protocol = "https"

    error_code_redirect_rules {
      error_code     = 404
      target_link    = "https://${var.spa_cdn_domain}/index.html"
      execution_mode = "redirect"
      target_code    = 302
    }

    http_response_header {
      name   = "Access-Control-Allow-Origin"
      value  = "*"
      action = "set"
    }
  }
}

resource "huaweicloud_cdn_domain" "api" {
  count        = var.enable_cdn ? 1 : 0
  name         = var.api_cdn_domain
  type         = "web"
  service_area = "outside_mainland_china"

  sources {
    origin      = huaweicloud_apig_instance.main.ingress_address
    origin_type = "ipaddr"
    active      = 1
  }

  configs {
    origin_protocol = "https"

    http_response_header {
      name   = "Access-Control-Allow-Origin"
      value  = "*"
      action = "set"
    }
  }
}

# ============================================================================
# 输出
# ============================================================================

output "spa_website_endpoint" {
  description = "OBS 静态网站托管访问地址（obs-website 端点，无需自定义域名即可直接访问）"
  value       = "https://${huaweicloud_obs_bucket.spa.bucket}.obs-website.${var.region}.myhuaweicloud.com"
}

output "api_endpoint" {
  description = "APIG 实例公网入口地址 + /v1/hello 路径（分组默认域名由网关创建后分配，可在控制台查看）"
  value       = "https://${huaweicloud_apig_instance.main.ingress_address}/v1/hello"
}

output "apig_instance_id" {
  description = "APIG 专享实例 ID（用于查询分组默认域名）"
  value       = huaweicloud_apig_instance.main.id
}

output "apig_group_id" {
  description = "APIG API 分组 ID（用于查询分组默认域名）"
  value       = huaweicloud_apig_group.main.id
}

output "apig_ingress_address" {
  description = "APIG 专享实例公网入口地址"
  value       = huaweicloud_apig_instance.main.ingress_address
}

output "spa_cdn_domain" {
  description = "单页应用 CDN 加速域名（enable_cdn=true 时有效）"
  value       = var.enable_cdn ? huaweicloud_cdn_domain.spa[0].name : "（未启用 CDN）"
}

output "api_cdn_domain" {
  description = "API CDN 加速域名（enable_cdn=true 时有效）"
  value       = var.enable_cdn ? huaweicloud_cdn_domain.api[0].name : "（未启用 CDN）"
}
