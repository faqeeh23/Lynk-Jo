#!/bin/bash
# ══════════════════════════════════════════════════════════════
# WAYNOH VPS Deployment Script
# Run this on your VPS after first-time SSH login
# Usage: chmod +x deploy.sh && ./deploy.sh
# ══════════════════════════════════════════════════════════════

set -e  # Exit on any error

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  WAYNOH Backend — VPS Deployment Script"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# ─── Step 1: Install Docker (if not installed) ────────────────
if ! command -v docker &> /dev/null; then
    echo "[1/6] Installing Docker..."
    curl -fsSL https://get.docker.com | sh
    sudo usermod -aG docker $USER
    echo "✅ Docker installed. Re-login may be needed."
else
    echo "[1/6] Docker already installed ✅"
fi

# ─── Step 2: Install Docker Compose Plugin ────────────────────
if ! docker compose version &> /dev/null; then
    echo "[2/6] Installing Docker Compose plugin..."
    sudo apt-get update -qq
    sudo apt-get install -y docker-compose-plugin
    echo "✅ Docker Compose installed"
else
    echo "[2/6] Docker Compose already installed ✅"
fi

# ─── Step 3: Check required files ─────────────────────────────
echo "[3/6] Checking required files..."

if [ ! -f ".env" ]; then
    echo "❌ ERROR: .env file not found!"
    echo "   Run: cp .env.production .env && nano .env"
    exit 1
fi

if [ ! -f "service-account.json" ]; then
    echo "❌ ERROR: service-account.json not found!"
    echo "   Upload it from Firebase Console > Project Settings > Service Accounts"
    exit 1
fi

echo "✅ Required files found"

# ─── Step 4: Update nginx.conf with actual domain ─────────────
echo "[4/6] Checking nginx.conf domain..."
if grep -q "YOUR_DOMAIN.com" nginx.conf; then
    echo "⚠️  WARNING: Update YOUR_DOMAIN.com in nginx.conf before running in production!"
fi

# ─── Step 5: Build and Start services ─────────────────────────
echo "[5/6] Building and starting services..."
docker compose pull meilisearch redis nginx  # Pull base images
docker compose build api                      # Build your FastAPI app
docker compose up -d                          # Start everything

# ─── Step 6: Health Check ─────────────────────────────────────
echo "[6/6] Waiting for services to start (60s)..."
sleep 20

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  Health Checks"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# API Health
if curl -sf http://localhost:8000/health > /dev/null; then
    echo "✅ FastAPI:       http://localhost:8000"
else
    echo "⏳ FastAPI:       Still loading (AI models take ~60s)"
fi

# Meilisearch Health
if curl -sf http://localhost:7700/health > /dev/null; then
    echo "✅ Meilisearch:   Running"
else
    echo "❌ Meilisearch:   Not responding"
fi

# Redis Health
if docker compose exec redis redis-cli ping 2>/dev/null | grep -q PONG; then
    echo "✅ Redis:         Running"
else
    echo "❌ Redis:         Not responding"
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  Next Steps:"
echo "  1. Point your domain DNS to this VPS IP"
echo "  2. Run SSL setup: ./ssl_setup.sh YOUR_DOMAIN.com"
echo "  3. Update nginx.conf with your domain"
echo "  4. docker compose restart nginx"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
