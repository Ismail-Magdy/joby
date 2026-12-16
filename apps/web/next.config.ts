import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  reactStrictMode: true,
  poweredByHeader: false,
  // This app is self-contained inside the monorepo: it has its own lockfile.
  turbopack: { root: import.meta.dirname },
};

export default nextConfig;
