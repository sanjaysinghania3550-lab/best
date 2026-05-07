# ChatApp - Deployment Guide

Complete guide to deploy your WhatsApp-style chat application on your own domain with HTTPS.

---

## Prerequisites

- A **VPS/Server** with Ubuntu 22.04+ (or any Linux)
- A **domain name** (e.g., `chat.yourdomain.com`)
- **SSH access** to your server
- Minimum specs: 1 vCPU, 1GB RAM, 20GB disk

---

## Option 1: Deploy with Docker (Recommended)

### Step 1: Install Docker & Docker Compose

```bash
# SSH into your server
ssh root@your-server-ip

# Install Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sh get-docker.sh

# Install Docker Compose
apt install docker-compose-plugin -y

# Verify
docker --version
docker compose version
```

### Step 2: Upload Your Project

```bash
# On your local machine, create a zip of the project
# (exclude node_modules, .next, db/*.db)
tar -czf chatapp.tar.gz \
  --exclude=node_modules \
  --exclude=.next \
  --exclude='db/*.db' \
  --exclude=.git \
  .

# Upload to server
scp chatapp.tar.gz root@your-server-ip:/opt/

# On the server, extract
cd /opt
mkdir -p chatapp && cd chatapp
tar -xzf ../chatapp.tar.gz
```

### Step 3: Configure Environment

```bash
cd /opt/chatapp

# Copy the environment template
cp .env.example .env

# Edit environment variables
nano .env
```

**Critical - Change these values:**

```env
# Generate a random secret:
# Run: openssl rand -base64 32
NEXTAUTH_SECRET="paste-your-random-secret-here"

# Your domain
NEXTAUTH_URL="https://chat.yourdomain.com"

# Database path (Docker volume will handle this)
DATABASE_URL="file:/app/data/chatapp.db"
```

### Step 4: Configure Caddy (Auto HTTPS)

```bash
# Edit the Caddy production config
nano Caddyfile.production
```

Replace `yourdomain.com` with your actual domain. Then rename it:

```bash
cp Caddyfile.production Caddyfile
```

### Step 5: Deploy!

```bash
# Build and start everything
docker compose up -d --build

# Seed the database with default users
docker compose run --rm chatapp npx prisma db seed

# View logs
docker compose logs -f
```

Your app is now live at `https://yourdomain.com`!

---

## Option 2: Deploy Without Docker (Manual)

### Step 1: Install Node.js & Bun

```bash
# Install Node.js 20+
curl -fsSL https://deb.nodesource.com/setup_20.x | bash -
apt install -y nodejs

# Install Bun
curl -fsSL https://bun.sh/install | bash
source ~/.bashrc
```

### Step 2: Upload & Setup

```bash
cd /opt
mkdir -p chatapp && cd chatapp
# Upload project files here (same as Option 1)

# Install dependencies
bun install

# Configure environment
cp .env.example .env
nano .env  # Edit NEXTAUTH_SECRET and NEXTAUTH_URL
```

### Step 3: Build & Initialize

```bash
# Generate Prisma client
npx prisma generate

# Setup database
npx prisma db push

# Seed users
npx prisma db seed

# Build for production
bun run build
```

### Step 4: Run with PM2

```bash
# Install PM2
npm install -g pm2

# Start the app
pm2 start .next/standalone/server.js --name chatapp

# Auto-restart on server reboot
pm2 save
pm2 startup
```

### Step 5: Setup NGINX + HTTPS

```bash
# Install NGINX & Certbot
apt install -y nginx certbot python3-certbot-nginx

# Copy the NGINX config
cp nginx.conf /etc/nginx/sites-available/chatapp
ln -s /etc/nginx/sites-available/chatapp /etc/nginx/sites-enabled/

# Edit domain in the config
nano /etc/nginx/sites-available/chatapp

# Test NGINX config
nginx -t

# Get SSL certificate (replace with your domain)
certbot --nginx -d chat.yourdomain.com

# Restart NGINX
systemctl restart nginx
```

---

## Default Login Credentials

| Role | Username | Password |
|------|----------|----------|
| **Super Admin** | `superadmin` | `Admin@123` |
| **Admin** | `admin` | `Admin@123` |
| **User** | `john` | `User@123` |
| **User** | `jane` | `User@123` |
| **User** | `alice` | `User@123` |
| **User** | `bob` | `User@123` |

> **IMPORTANT:** Change these passwords immediately after first login!

---

## DNS Setup

At your domain registrar, add an **A record** pointing to your server:

```
Type: A
Name: chat (or @ for root)
Value: your-server-ip
TTL: 300
```

Wait 5-10 minutes for DNS propagation, then deploy.

---

## Updating the App

### With Docker:
```bash
cd /opt/chatapp
git pull  # or re-upload files
docker compose up -d --build
```

### Without Docker:
```bash
cd /opt/chatapp
git pull
bun install
npx prisma db push
bun run build
pm2 restart chatapp
```

---

## Useful Commands

### Docker:
```bash
docker compose logs -f          # View live logs
docker compose down              # Stop app
docker compose restart           # Restart app
docker compose up -d --build     # Rebuild & restart
```

### PM2:
```bash
pm2 logs chatapp     # View logs
pm2 restart chatapp  # Restart
pm2 stop chatapp     # Stop
pm2 monit            # Monitor
```

### Database:
```bash
npx prisma studio    # Open database GUI
npx prisma db push   # Sync schema changes
npx prisma db seed   # Re-seed data
```

---

## Production Checklist

- [ ] Change `NEXTAUTH_SECRET` to a random value
- [ ] Set `NEXTAUTH_URL` to your domain
- [ ] Change all default user passwords
- [ ] Set up DNS A record
- [ ] Configure HTTPS (Caddy or NGINX + Certbot)
- [ ] Set up server firewall (allow ports 80, 443)
- [ ] Enable automatic backups for `/app/data/` or `/opt/chatapp/db/`
- [ ] Set up monitoring (optional)

---

## Troubleshooting

**Port 3000 already in use:**
```bash
lsof -i :3000  # Find process
kill -9 <PID>  # Kill it
```

**Database errors:**
```bash
npx prisma generate   # Regenerate client
npx prisma db push    # Re-sync schema
```

**HTTPS not working:**
- Ensure DNS A record points to correct IP
- Wait 10+ minutes for DNS propagation
- Check Caddy/NGINX logs for errors
- Ensure ports 80 and 443 are open in firewall

**Calls not working across networks:**
- Configure a TURN server in `.env`
- Recommended: [Twilio Network Traversal](https://www.twilio.com/docs/stun-turn)
- Free option: [Metered TURN](https://metered.ca/tools/openrelay)

---

## Architecture

```
Internet → Caddy/NGINX (HTTPS) → Next.js (port 3000) → SQLite/PostgreSQL
                                      ↓
                               Socket.io (realtime)
                                      ↓
                              WebRTC (voice/video)
```
