"use client";

import { useState } from "react";

export function CopyButton({ href, label }: { href: string; label: string }) {
  const [state, setState] = useState<"idle" | "busy" | "ok" | "err">("idle");

  async function copy() {
    setState("busy");
    try {
      const res = await fetch(href, { cache: "no-store" });
      if (!res.ok) throw new Error(String(res.status));
      await navigator.clipboard.writeText(await res.text());
      setState("ok");
    } catch {
      setState("err");
    }
    setTimeout(() => setState("idle"), 3000);
  }

  const text =
    state === "busy"
      ? "读取中…"
      : state === "ok"
        ? "已复制 ✓ 去 PowerShell 7 粘贴回车"
        : state === "err"
          ? "复制失败:请改用下方下载"
          : label;

  return (
    <button
      type="button"
      onClick={copy}
      disabled={state === "busy"}
      className="rounded-xl bg-emerald-600 px-5 py-3 text-sm font-semibold text-white shadow hover:bg-emerald-700 disabled:opacity-60"
    >
      {text}
    </button>
  );
}
