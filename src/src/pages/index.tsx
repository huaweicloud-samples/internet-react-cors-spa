import Head from "next/head";
import Image from "next/image";
import styles from "@/styles/Home.module.css";

import useSWR from "swr";

import logo from "../../public/logo.svg";

// 后端接口地址：构建前通过环境变量注入，例如
//   NEXT_PUBLIC_API_ENDPOINT=https://<分组默认域名>/v1/hello
// 分组默认域名由 API 网关在创建分组后自动分配，形如
//   <group-id>.apic.<region>.huaweicloudapis.com
// 可通过控制台的「API 分组」页面查看，或由本仓库 infra/ 下的 Terraform 输出给出。
const APIEndPoint =
  process.env.NEXT_PUBLIC_API_ENDPOINT ||
  "https://<group-id>.apic.<region>.huaweicloudapis.com/v1/hello";

export default function Home() {
  return (
    <>
      <Head>
        <title>Demo App</title>
        <meta name="description" content="React CORS single page application" />
        <meta name="viewport" content="width=device-width, initial-scale=1" />
        <link rel="icon" href="/favicon.svg" />
      </Head>
      <div className={`${styles.page}`}>
        <main className={styles.main}>
          <p>
            这是一个基于 React 的单页应用（SPA），静态资源托管在对象存储并通过内容分发网络对外提供服务。
          </p>
          <p>
            页面通过跨域请求（CORS）调用部署在 API 网关上的简易 REST 接口，接口返回一段固定 JSON 消息。
          </p>
          <img src={logo.src} className={styles.app_mainlogo} alt="logo" />

          <HelloWorld />

          <div className={styles.ctas}>
            <a
              className={styles.primary}
              href="https://support.huaweicloud.com/intl/en-us/productdesc-obs/obs_01_001.html"
              target="_blank"
              rel="noopener noreferrer"
            >
              对象存储服务文档
            </a>
            <a
              href="https://support.huaweicloud.com/intl/en-us/productdesc-apig/apig_01_0001.html"
              target="_blank"
              rel="noopener noreferrer"
              className={styles.secondary}
            >
              API 网关文档
            </a>
          </div>
        </main>
      </div>
    </>
  );
}

const fetcher = (url: string) => fetch(url).then((res) => res.json());

function HelloWorld() {
  const { data, error } = useSWR(APIEndPoint, fetcher);

  if (error) return <div>调用 REST 接口失败：{error.message}</div>;
  if (!data) return <div>加载中...</div>;

  return <div>{data.message}</div>;
}
