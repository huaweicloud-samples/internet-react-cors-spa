# 架构说明

本实践演示一个典型的「静态单页应用 + 简易 REST 接口」Web 架构在华为云上的落地方式：前端为 React 单页应用（SPA），静态资源托管在对象存储并通过内容分发网络对外提供；后端为一个返回固定 JSON 的简易接口，部署在 API 网关上，并通过跨域（CORS）供前端调用。

## 架构图

```mermaid
flowchart LR
    Browser[浏览器 / 用户]

    subgraph Edge[接入与分发层]
        CDNSPA[内容分发网络<br/>（单页应用加速）]
        CDNAPI[内容分发网络<br/>（接口加速，可选）]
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

## 关键组件

- **对象存储 OBS（静态资源桶）**：存放 `next build` 产出的静态文件（`out/` 目录）。开启静态网站托管，默认首页 `index.html`，并将 404 回退到 `index.html` 以支持 SPA 前端路由。
- **内容分发网络 CDN（单页应用加速）**：将 OBS 作为源站进行边缘加速，提供低延迟访问；可配置 404→`/index.html` 的自定义错误页。生产环境建议为加速域名配置 CNAME 与备案。
- **API 网关 APIG**：承载 `GET /v1/hello` 接口，后端类型为 MOCK，直接返回 `{"message": "Hello World!"}`，并开启 CORS 允许跨域调用。
- **内容分发网络 CDN（接口加速，可选）**：将 APIG 默认域名作为源站进行加速，进一步优化接口访问体验。

## 请求链路

1. 用户访问站点（通过 CDN 加速域名或 OBS 静态网站地址）。
2. 浏览器加载 SPA，SPA 通过 `fetch` 调用 `/v1/hello` 接口。
3. 请求经 APIG（可经 CDN 加速）命中 MOCK 后端，返回 `{"message": "Hello World!"}`。
4. SPA 将消息渲染到页面。

## 配置要点

- **跨域（CORS）**：接口层由 APIG 的 CORS 开关统一处理 `Access-Control-Allow-Origin`；如启用接口 CDN，可在 CDN 响应头中追加同源 CORS 头。
- **回源协议**：CDN 回源 OBS / APIG 统一使用 HTTPS。
- **静态站点回退**：OBS 静态网站将错误文档设为 `index.html`，保证深层路由刷新不出现 404。
- **安全加固（生产建议）**：示例将 OBS 桶设为公开读以直接提供静态站点；如需更严格的控制，可改为私有桶 + CDN 私有桶回源鉴权，或仅通过 CDN 域名对外暴露。
