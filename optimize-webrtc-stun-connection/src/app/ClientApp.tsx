"use client";

import dynamic from "next/dynamic";

// The whole app talks to browser-only APIs (WebRTC, WebCrypto, localStorage): render it client-side only.
const Root = dynamic(() => import("@/xingyi/Root"), {
  ssr: false,
  loading: () => (
    <div className="fixed inset-0 grid place-items-center bg-slate-950">
      <div className="h-7 w-7 animate-spin rounded-full border-[3px] border-slate-700 border-t-violet-500" />
    </div>
  ),
});

export default function ClientApp() {
  return <Root />;
}
