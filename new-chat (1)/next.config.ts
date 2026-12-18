import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  async redirects() {
    return [
      { source: "/xingyi", destination: "/xingyi/index.html", permanent: false },
      { source: "/xingyi/", destination: "/xingyi/index.html", permanent: false },
    ];
  },
};

export default nextConfig;
