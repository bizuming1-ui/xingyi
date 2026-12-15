import { Component, useEffect, type ErrorInfo, type ReactNode } from "react";
import App from "./xingyi/Shell";

/** Last line of defence: a render error must never leave the user with a blank page. */
class Boundary extends Component<{ children: ReactNode }, { error: Error | null }> {
  state = { error: null as Error | null };
  static getDerivedStateFromError(error: Error) {
    return { error };
  }
  componentDidCatch(error: Error, info: ErrorInfo) {
    console.error(error, info.componentStack);
  }
  render() {
    if (!this.state.error) return this.props.children;
    return (
      <div className="h-full grid place-items-center p-6 text-center text-slate-200">
        <div className="max-w-sm space-y-3">
          <h1 className="text-lg font-semibold">Something went wrong</h1>
          <p className="text-sm text-slate-400 break-words">{this.state.error.message}</p>
          <div className="flex justify-center gap-2">
            <button className="rounded-lg bg-violet-600 hover:bg-violet-500 px-4 py-2 text-sm" onClick={() => location.reload()}>
              Reload
            </button>
            <button
              className="rounded-lg bg-slate-800 hover:bg-slate-700 px-4 py-2 text-sm"
              onClick={() => {
                try {
                  localStorage.clear();
                } catch {
                  /* storage unavailable */
                }
                location.hash = "";
                location.reload();
              }}
            >
              Reset &amp; reload
            </button>
          </div>
        </div>
      </div>
    );
  }
}

export default function Root() {
  useEffect(() => {
    // a stray promise rejection (e.g. a signalling channel failing) must not break the UI
    const onRej = (e: PromiseRejectionEvent) => {
      console.warn("unhandled rejection:", e.reason);
      e.preventDefault();
    };
    window.addEventListener("unhandledrejection", onRej);
    (window as unknown as { __appMounted?: boolean }).__appMounted = true;
    document.getElementById("boot")?.remove();
    return () => window.removeEventListener("unhandledrejection", onRej);
  }, []);

  return (
    <Boundary>
      <div className="h-full">
        <App />
      </div>
    </Boundary>
  );
}
