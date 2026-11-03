# ============================================================================
# 变量定义 — React CORS 单页应用（华为云实践）
# 凭据（AK/SK）一律通过环境变量注入，不在此文件或任何 .tf 中硬编码（C8）
#   export HW_ACCESS_KEY="<AK>"
#   export HW_SECRET_KEY="<SK>"
# ============================================================================

variable "region" {
  description = "华为云区域，例如 cn-north-4（北京四）"
  type        = string
  default     = "cn-north-4"
}

variable "project_name" {
  description = "项目名称，用于资源命名前缀"
  type        = string
  default     = "react-cors-spa"
}

variable "spa_bucket_name" {
  description = "存放单页应用构建产物的 OBS 桶名（全局唯一，须符合 OBS 命名规范）"
  type        = string
  default     = "react-cors-spa-assets"
}

variable "logs_bucket_name" {
  description = "存放访问日志的 OBS 桶名（全局唯一）"
  type        = string
  default     = "react-cors-spa-logs"
}

variable "spa_cdn_domain" {
  description = "为单页应用加速的 CDN 域名（须为已备案域名；国际加速可免备案）"
  type        = string
  default     = "spa.example.com"
}

variable "api_cdn_domain" {
  description = "为 API 加速的 CDN 域名（须为已备案域名；国际加速可免备案）"
  type        = string
  default     = "api.example.com"
}

variable "enable_cdn" {
  description = "是否创建 CDN 加速域名（生产推荐；需自备已备案域名并配置 CNAME）"
  type        = bool
  default     = true
}
