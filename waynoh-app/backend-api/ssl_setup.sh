#!/bin/bash
# ══════════════════════════════════════════════════════════════
# SSL Setup Script — Run ONCE after deploy.sh
# Usage: chmod +x ssl_setup.sh && ./ssl_setup.sh api.yourdomain.com
# ══════════════════════════════════════════════════════════════

set -e

DOMAIN=$1

if [ -z "$DOMAIN" ]; then
    echo "Usage: ./ssl_setup.sh YOUR_DOMAIN.com"
    exit 1
fi

echo "Setting up SSL for: $DOMAIN"

# Stop nginx temporarily for standalone certbot
docker compose stop nginx

# Install certbot
sudo apt-get install -y certbot

# Get certificate
sudo certbot certonly --standalone \
    --non-interactive \
    --agree-tos \
    --email admin@$DOMAIN \
    -d $DOMAIN

# Update nginx.conf with actual domain
sed -i "s/YOUR_DOMAIN.com/$DOMAIN/g" nginx.conf
echo "✅ Updated nginx.conf with domain: $DOMAIN"

# Restart nginx
docker compose start nginx

echo ""
echo "✅ SSL setup complete!"
echo "   Your API is now available at: https://$DOMAIN"
echo ""
echo "   Test it: curl https://$DOMAIN/health"
