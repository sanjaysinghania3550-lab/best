#!/bin/bash
# ============================================
# ChatApp - Quick Deploy Without Docker
# ============================================
# For servers where Docker is not available
# Requires: Node.js 20+, Bun runtime
#
# Usage:
#   chmod +x deploy-standalone.sh
#   ./deploy-standalone.sh
#

set -e

echo "=========================================="
echo "  ChatApp - Standalone Deployment"
echo "=========================================="

# Check Node.js
if ! command -v node &> /dev/null; then
    echo "ERROR: Node.js is not installed."
    echo "Install it: https://nodejs.org/ or curl -fsSL https://bun.sh/install | bash"
    exit 1
fi

NODE_VERSION=$(node -v | cut -d'v' -f2 | cut -d'.' -f1)
if [ "$NODE_VERSION" -lt 18 ]; then
    echo "ERROR: Node.js 18+ required. Current: $(node -v)"
    exit 1
fi

# Check if .env exists
if [ ! -f .env ]; then
    echo "Creating .env from template..."
    cp .env.example .env
    echo "IMPORTANT: Edit .env and set NEXTAUTH_SECRET and NEXTAUTH_URL before continuing!"
    read -p "Press Enter after editing .env..." dummy
fi

# Install dependencies
echo "[1/6] Installing dependencies..."
bun install

# Generate Prisma client
echo "[2/6] Generating Prisma client..."
npx prisma generate

# Push database schema
echo "[3/6] Setting up database..."
npx prisma db push --skip-generate

# Seed database
echo "[4/6] Seeding database..."
npx prisma db seed || echo "Seed may have already run"

# Build application
echo "[5/6] Building application..."
bun run build

echo "[6/6] Setup complete!"
echo ""
echo "=========================================="
echo "  To start the app, run:"
echo "    bun run start"
echo ""
echo "  Or use PM2 for process management:"
echo "    npm install -g pm2"
echo "    pm2 start .next/standalone/server.js --name chatapp"
echo "    pm2 save"
echo "    pm2 startup"
echo "=========================================="
