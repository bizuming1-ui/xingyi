export type Lang = "c" | "cpp" | "rust" | "python" | "cuda" | "javascript" | "typescript" | "markdown" | "text";

export interface LangInfo {
  label: string;
  badge: string;
  color: string;
  runner: "godbolt" | "browser" | "pyodide" | "none";
  args: string;
  note?: string;
}

export const LANGS: Record<Lang, LangInfo> = {
  c: { label: "C", badge: "C", color: "#60a5fa", runner: "godbolt", args: "-O2 -std=c17 -Wall" },
  cpp: { label: "C++", badge: "C++", color: "#818cf8", runner: "godbolt", args: "-O2 -std=c++20 -Wall" },
  rust: { label: "Rust", badge: "Rs", color: "#fb923c", runner: "godbolt", args: "-C opt-level=2 --edition=2021" },
  python: { label: "Python", badge: "Py", color: "#facc15", runner: "pyodide", args: "" },
  cuda: {
    label: "CUDA",
    badge: "CU",
    color: "#4ade80",
    runner: "godbolt",
    args: "-O2 -arch=sm_80 -ptx",
    note: "No GPU in the sandbox: nvcc compiles to PTX, which is shown instead of running.",
  },
  javascript: { label: "JavaScript", badge: "JS", color: "#fde047", runner: "browser", args: "" },
  typescript: { label: "TypeScript", badge: "TS", color: "#38bdf8", runner: "browser", args: "" },
  markdown: { label: "Markdown", badge: "MD", color: "#94a3b8", runner: "none", args: "" },
  text: { label: "Text", badge: "TXT", color: "#94a3b8", runner: "none", args: "" },
};

export function langOf(name: string): Lang {
  const ext = name.toLowerCase().split(".").pop() ?? "";
  switch (ext) {
    case "c":
    case "h":
      return "c";
    case "cpp":
    case "cc":
    case "cxx":
    case "hpp":
    case "hh":
      return "cpp";
    case "rs":
      return "rust";
    case "py":
      return "python";
    case "cu":
    case "cuh":
      return "cuda";
    case "js":
    case "mjs":
    case "jsx":
      return "javascript";
    case "ts":
    case "tsx":
      return "typescript";
    case "md":
      return "markdown";
    default:
      return "text";
  }
}

export const isRunnable = (name: string) => {
  const n = name.toLowerCase();
  if (/\.(h|hpp|hh|cuh)$/.test(n)) return false;
  return LANGS[langOf(name)].runner !== "none";
};

export const STARTER_FILES: { name: string; text: string }[] = [
  {
    name: "main.c",
    text: String.raw`#include <stdio.h>
#include "mathx.h"

int main(void) {
    printf("Hello from C - edited together in real time!\n");
    for (int i = 0; i < 10; i++) {
        printf("fib(%d) = %ld\n", i, fib(i));
    }
    return 0;
}
`,
  },
  {
    name: "mathx.h",
    text: String.raw`#ifndef MATHX_H
#define MATHX_H

/* Workspace headers are inlined automatically when you run main.c */
static inline long fib(int n) {
    return n < 2 ? n : fib(n - 1) + fib(n - 2);
}

#endif
`,
  },
  {
    name: "main.cpp",
    text: String.raw`#include <algorithm>
#include <iostream>
#include <numeric>
#include <vector>

int main() {
    std::vector<int> v(10);
    std::iota(v.begin(), v.end(), 1);
    std::reverse(v.begin(), v.end());

    int sum = std::accumulate(v.begin(), v.end(), 0);
    std::cout << "Hello from C++20! sum = " << sum << "\n";
    for (int x : v) std::cout << x << ' ';
    std::cout << '\n';
}
`,
  },
  {
    name: "main.rs",
    text: String.raw`mod util; // inlined from util.rs when you run main.rs

fn main() {
    println!("Hello from Rust!");
    let squares: Vec<u64> = (1..=10).map(util::square).collect();
    println!("{:?}", squares);
}
`,
  },
  {
    name: "util.rs",
    text: String.raw`pub fn square(x: u64) -> u64 {
    x * x
}
`,
  },
  {
    name: "main.py",
    text: String.raw`import statistics
from helpers import greet

print(greet("Python"))
data = [3, 1, 4, 1, 5, 9, 2, 6]
print("mean =", statistics.mean(data), "| sorted =", sorted(data))
`,
  },
  {
    name: "helpers.py",
    text: String.raw`def greet(name: str) -> str:
    return f"Hello from {name}, running right inside your browser (Pyodide)!"
`,
  },
  {
    name: "vec_add.cu",
    text: String.raw`#include <cstdio>
#include <cuda_runtime.h>

// Compiled with nvcc to PTX (no GPU is available in the sandbox).
__global__ void vecAdd(const float* a, const float* b, float* c, int n) {
    int i = blockIdx.x * blockDim.x + threadIdx.x;
    if (i < n) c[i] = a[i] + b[i];
}

int main() {
    const int n = 1 << 20;
    size_t bytes = n * sizeof(float);
    float *a, *b, *c;
    cudaMallocManaged(&a, bytes);
    cudaMallocManaged(&b, bytes);
    cudaMallocManaged(&c, bytes);
    for (int i = 0; i < n; i++) { a[i] = 1.0f; b[i] = 2.0f; }

    vecAdd<<<(n + 255) / 256, 256>>>(a, b, c, n);
    cudaDeviceSynchronize();

    printf("c[0] = %f\n", c[0]);
    cudaFree(a); cudaFree(b); cudaFree(c);
    return 0;
}
`,
  },
  {
    name: "app.ts",
    text: String.raw`interface Point {
  x: number;
  y: number;
}

const dist = (a: Point, b: Point): number => Math.hypot(a.x - b.x, a.y - b.y);

console.log("Hello from TypeScript!");
console.log("distance =", dist({ x: 0, y: 0 }, { x: 3, y: 4 }));
`,
  },
  {
    name: "script.js",
    text: String.raw`const squares = Array.from({ length: 8 }, (_, i) => i * i);
console.log("Hello from JavaScript!", squares);
`,
  },
  {
    name: "NOTES.md",
    text: String.raw`# Shared workspace

Everyone in the room edits these files live (operational transform, owner = authority).

- **Run** executes the active file: JS/TS and Python run in *your* browser,
  C / C++ / Rust compile and run remotely (Compiler Explorer), CUDA compiles to PTX.
- Output of every run is shared with the whole room.
`,
  },
];
