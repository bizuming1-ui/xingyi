import type { Metadata } from "next";
import type { ReactNode } from "react";
import "./globals.css";

export const metadata: Metadata = {
  title: "CU 45.3 — 从机最小化共享屏幕 · 一定做完任务",
  description: "CU 45.3 完整 PowerShell 7 代码、需要更新的 GitHub 文件清单与运行步骤。",
};

export default function RootLayout({ children }: { children: ReactNode }) {
  return (
    <html lang="zh-CN">
      <body className="bg-slate-100 text-slate-900 antialiased">{children}</body>
    </html>
  );
}
