import { useSyncExternalStore } from "react";

/** Tiny observable store, compatible with useSyncExternalStore. */
export class Store<T> {
  private value: T;
  private subs = new Set<() => void>();
  constructor(initial: T) {
    this.value = initial;
  }
  get = () => this.value;
  set(next: T | ((prev: T) => T)) {
    this.value = typeof next === "function" ? (next as (p: T) => T)(this.value) : next;
    this.subs.forEach((f) => f());
  }
  patch(p: Partial<T>) {
    this.set((v) => ({ ...v, ...p }));
  }
  subscribe = (fn: () => void) => {
    this.subs.add(fn);
    return () => {
      this.subs.delete(fn);
    };
  };
}

export function useStore<T>(s: Store<T>): T {
  return useSyncExternalStore(s.subscribe, s.get);
}

export const uid = (n = 10) => {
  const a = new Uint8Array(n);
  crypto.getRandomValues(a);
  return Array.from(a, (b) => "abcdefghijklmnopqrstuvwxyz0123456789"[b % 36]).join("");
};
