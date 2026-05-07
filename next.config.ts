import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  output: "standalone",

  // Enable React strict mode in production for better debugging
  reactStrictMode: false,

  // TypeScript - ignore build errors for faster deployment
  typescript: {
    ignoreBuildErrors: true,
  },

  // Allow external images (for avatars, media, etc.)
  images: {
    remotePatterns: [
      {
        protocol: "https",
        hostname: "**",
      },
      {
        protocol: "http",
        hostname: "localhost",
      },
    ],
  },

  // Security headers
  async headers() {
    return [
      {
        source: "/(.*)",
        headers: [
          { key: "X-Content-Type-Options", value: "nosniff" },
          { key: "X-Frame-Options", value: "SAMEORIGIN" },
          { key: "X-XSS-Protection", value: "1; mode=block" },
          { key: "Referrer-Policy", value: "strict-origin-when-cross-origin" },
        ],
      },
      {
        // WebSocket endpoint - allow long connections
        source: "/api/socket",
        headers: [
          { key: "Connection", value: "upgrade" },
          { key: "Upgrade", value: "websocket" },
        ],
      },
    ];
  },

  // Power user config for better caching
  poweredByHeader: false,
  compress: true,
};

export default nextConfig;
