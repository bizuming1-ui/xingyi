import type { Metadata } from "next";
import type { ReactNode } from "react";
import "./globals.css";

export const metadata: Metadata = {
  title: "xingyi CU 47.0 · 嘉立创EDA 桥接",
  description: "CU 47.0: 嘉立创EDA 专业版桥接随 CU 启动,主机与从机各自连接,完整 PowerShell 7 代码下载。",
};

export default function RootLayout({ children }: { children: ReactNode }) {
  return (
    <html lang="zh-CN">
      <body className="bg-slate-100 text-slate-900 antialiased">{children}</body>
    </html>
  );
}
