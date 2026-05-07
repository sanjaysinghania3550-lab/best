#!/bin/bash
# ============================================
# ChatApp - Production Deployment Script
# ============================================
# Run this script on your VPS/server to deploy
# Usage: chmod +x deploy.sh && ./deploy.sh
#

set -e

echo "=========================================="
echo "  ChatApp - Production Deployment"
echo "=========================================="

# ---- Check requirements ----
command -v docker >/dev/null 2>&1 || { echo "ERROR: Docker is not installed. Install it first: https://docs.docker.com/get-docker/"; exit 1; }
command -v docker-compose >/dev/null 2>&1 || command -v docker compose >/dev/null 2>&1 || { echo "ERROR: Docker Compose is not installed."; exit 1; }

# ---- Configuration ----
if [ ! -f .env ]; then
    echo ""
    echo "No .env file found. Creating from template..."
    cp .env.example .env
    echo ""
    echo "IMPORTANT: Edit .env file before continuing!"
    echo "  1. Set NEXTAUTH_SECRET to a random string (run: openssl rand -base64 32)"
    echo "  2. Set NEXTAUTH_URL to your domain (e.g., https://yourdomain.com)"
    echo ""
    read -p "Press Enter after editing .env to continue..." dummy
fi

# ---- Generate Prisma Client ----
echo "[1/5] Generating Prisma client..."
npx prisma generate

# ---- Build Docker Image ----
echo "[2/5] Building Docker image..."
docker compose build --no-cache

# ---- Initialize Database ----
echo "[3/5] Initializing database..."
docker compose run --rm chatapp npx prisma db push --skip-generate

# ---- Seed Database ----
echo "[4/5] Seeding database with default users..."
docker compose run --rm chatapp npx prisma db seed || echo "Warning: Seed may have already run"

# ---- Start Application ----
echo "[5/5] Starting ChatApp..."
docker compose up -d

echo ""
echo "=========================================="
echo "  Deployment Complete!"
echo "=========================================="
echo ""
echo "  App URL:    https://yourdomain.com"
echo "  Health:     http://localhost:3000"
echo ""
echo "  Default Credentials:"
echo "    Superadmin: superadmin / Admin@123"
echo "    Admin:      admin / Admin@123"
echo "    User:       john / User@123"
echo ""
echo "  Commands:"
echo "    docker compose logs -f     # View logs"
echo "    docker compose down        # Stop app"
echo "    docker compose up -d --build  # Update & restart"
echo "=========================================="
