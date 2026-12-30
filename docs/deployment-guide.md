# 部署指导书

本指导书说明如何将本实践的「前端静态资源」与「后端接口」部署到华为云。整体流程：先用 Terraform 创建基础设施（OBS 桶、APIG 接口、可选 CDN 域名），再将前端构建产物上传到 OBS 桶。

> 凭据（访问密钥）一律通过环境变量注入，不在任何文件中硬编码。详见第 1 步。

## 1. 前置准备

```bash
# 安装并初始化 Terraform 后，注入访问密钥（仅本次会话生效）
export HW_ACCESS_KEY="<AK>"
export HW_SECRET_KEY="<SK>"

# 进入基础设施目录
cd infra

# 初始化
terraform init
```

## 2. 部署基础设施

```bash
# 预演资源变更
terraform plan

# 执行部署
terraform apply -auto-approve
```

部署完成后，记录以下输出（后续步骤会用到）：

```bash
terraform output
```

- `spa_website_endpoint`：对象存储静态网站地址，可直接访问站点（无需自定义域名）。
- `api_endpoint`：APIG 默认域名下的 `/v1/hello` 接口地址，可直接调用（无需自定义域名）。
- `spa_cdn_domain` / `api_cdn_domain`：若启用了 CDN，为对应的加速域名（需完成 CNAME 与备案后生效）。

## 3. 构建前端

返回仓库根目录下的 `src/` 目录（即前端应用目录）：

```bash
# 进入前端应用目录
cd ../src

# 安装依赖
yarn install

# 注入接口地址后构建（也可在 index.tsx 中直接替换占位地址）
export NEXT_PUBLIC_API_ENDPOINT="<上一步的 api_endpoint>"

# 构建静态产物到 out/ 目录
yarn build
```

构建成功后，静态文件位于 `src/out/`。

## 4. 上传静态资源到对象存储

将 `src/out/` 目录下的全部内容上传到 Terraform 创建的 OBS 静态资源桶。可使用 obsutil 或控制台上传：

```bash
# 示例（obsutil）：将 out/ 同步到桶内根路径
obsutil cp -r ./out obs://<spa_bucket_name> -f
```

上传完成后，通过 `spa_website_endpoint`（或 CDN 加速域名）即可访问单页应用；页面会自动调用 `api_endpoint` 并展示返回的 JSON 消息。

## 5. 验证

- 浏览器打开站点地址，页面应显示从接口获取的 `Hello World!` 消息。
- 直接调用接口地址，应返回 `{"message": "Hello World!"}` 且响应头包含 CORS 相关字段。

## 6. 清理

```bash
# 进入基础设施目录
cd infra

# 释放全部资源
terraform destroy -auto-approve
```

> 对象存储中通过控制台 / obsutil 手动上传的文件不会随 `terraform destroy` 自动删除，请按需手动清理。
