import { X } from "lucide-react";
import type { ButtonHTMLAttributes, ReactNode } from "react";
import { useEffect } from "react";
import { cn } from "../utils/cn";

type Variant = "primary" | "ghost" | "danger" | "soft" | "success";

export function Button({
  variant = "soft",
  size = "md",
  className,
  ...p
}: ButtonHTMLAttributes<HTMLButtonElement> & { variant?: Variant; size?: "sm" | "md" | "icon" }) {
  const v: Record<Variant, string> = {
    primary: "bg-violet-600 hover:bg-violet-500 text-white shadow-lg shadow-violet-900/30",
    success: "bg-emerald-600 hover:bg-emerald-500 text-white",
    danger: "bg-rose-600/90 hover:bg-rose-500 text-white",
    soft: "bg-slate-800 hover:bg-slate-700 text-slate-100 border border-slate-700/70",
    ghost: "hover:bg-slate-800 text-slate-300",
  };
  const s = { sm: "h-7 px-2.5 text-xs gap-1.5", md: "h-9 px-3.5 text-sm gap-2", icon: "h-8 w-8 justify-center" }[size];
  return (
    <button
      {...p}
      className={cn(
        "inline-flex items-center rounded-lg font-medium transition-colors disabled:opacity-40 disabled:pointer-events-none select-none shrink-0",
        v[variant],
        s,
        className,
      )}
    />
  );
}

export function Badge({ children, className, title }: { children: ReactNode; className?: string; title?: string }) {
  return (
    <span
      title={title}
      className={cn(
        "inline-flex items-center gap-1 rounded-md px-1.5 py-0.5 text-[11px] font-medium bg-slate-800 text-slate-300 border border-slate-700/60",
        className,
      )}
    >
      {children}
    </span>
  );
}

export function Modal({
  title,
  onClose,
  children,
  wide,
}: {
  title: ReactNode;
  onClose: () => void;
  children: ReactNode;
  wide?: boolean;
}) {
  useEffect(() => {
    const h = (e: KeyboardEvent) => e.key === "Escape" && onClose();
    window.addEventListener("keydown", h);
    return () => window.removeEventListener("keydown", h);
  }, [onClose]);
  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center p-3 bg-black/60 backdrop-blur-sm" onMouseDown={onClose}>
      <div
        onMouseDown={(e) => e.stopPropagation()}
        className={cn(
          "w-full max-h-[90vh] overflow-hidden flex flex-col rounded-2xl bg-slate-900 border border-slate-700/70 shadow-2xl",
          wide ? "max-w-3xl" : "max-w-lg",
        )}
      >
        <div className="flex items-center justify-between px-5 py-3.5 border-b border-slate-800">
          <h2 className="font-semibold text-slate-100 flex items-center gap-2">{title}</h2>
          <Button variant="ghost" size="icon" onClick={onClose} aria-label="Close">
            <X size={16} />
          </Button>
        </div>
        <div className="overflow-auto p-5">{children}</div>
      </div>
    </div>
  );
}

export function Field({ label, hint, children }: { label: string; hint?: string; children: ReactNode }) {
  return (
    <label className="block">
      <span className="block text-xs font-medium text-slate-400 mb-1">{label}</span>
      {children}
      {hint && <span className="block text-[11px] text-slate-500 mt-1">{hint}</span>}
    </label>
  );
}

export const inputCls =
  "w-full h-9 rounded-lg bg-slate-950 border border-slate-700 px-3 text-sm text-slate-100 placeholder:text-slate-600 outline-none focus:border-violet-500 focus:ring-1 focus:ring-violet-500/40";

export function Toggle({ checked, onChange, label }: { checked: boolean; onChange: (v: boolean) => void; label: ReactNode }) {
  return (
    <label className="flex items-center gap-2.5 cursor-pointer text-sm text-slate-200 select-none">
      <span
        role="switch"
        aria-checked={checked}
        onClick={() => onChange(!checked)}
        className={cn("relative h-5 w-9 rounded-full transition-colors shrink-0", checked ? "bg-violet-600" : "bg-slate-700")}
      >
        <span className={cn("absolute top-0.5 h-4 w-4 rounded-full bg-white transition-all", checked ? "left-[18px]" : "left-0.5")} />
      </span>
      {label}
    </label>
  );
}

export function copyText(t: string) {
  if (navigator.clipboard?.writeText) return navigator.clipboard.writeText(t).catch(() => legacyCopy(t));
  legacyCopy(t);
  return Promise.resolve();
}
function legacyCopy(t: string) {
  const ta = document.createElement("textarea");
  ta.value = t;
  ta.style.position = "fixed";
  ta.style.opacity = "0";
  document.body.appendChild(ta);
  ta.select();
  try {
    document.execCommand("copy");
  } catch {
    /* noop */
  }
  ta.remove();
}
