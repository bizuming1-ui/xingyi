import type { Metadata } from "next";
import type { ReactNode } from "react";
import "./globals.css";

export const metadata: Metadata = {
  title: "CU 45.0 主从集群版 · 交付与使用指南",
  description: "xingyi / Computer Use 45.0:同一份 PowerShell 7 代码自动分辨主机、从机,一个需求多台电脑协同完成。",
};

export default function RootLayout({ children }: { children: ReactNode }) {
  return (
    <html lang="zh-CN">
      <body className="bg-slate-100 text-slate-900 antialiased">{children}</body>
    </html>
  );
}
