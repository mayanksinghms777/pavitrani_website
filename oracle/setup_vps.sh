#!/usr/bin/env bash
# Automated Setup Script for Pavitrani Jewellers on Oracle Cloud Free Tier VPS (Ubuntu 24.04)
# Run on the VPS as ubuntu with sudo: sudo bash setup_vps.sh

set -e

echo "=========================================================="
echo "  Setting up Pavitrani Jewellers on Oracle Cloud VPS"
echo "  Domain: pavitrani.com / www.pavitrani.com"
echo "=========================================================="

# 1. Update packages
echo "--> Updating system packages..."
apt-get update -y

# 2. Install Nginx, Certbot & Utilities (without altering Docker)
echo "--> Installing Nginx, Certbot, and rsync..."
DEBIAN_FRONTEND=noninteractive apt-get install -y nginx certbot python3-certbot-nginx rsync curl

# Check Docker status to assure non-interference
if command -v docker >/dev/null 2>&1; then
    echo "--> Note: Docker detected. Preserving all running Docker containers and FORWARD/DOCKER chains."
fi

# 3. Create Web Directory
echo "--> Creating web root at /var/www/pavitrani/dist..."
mkdir -p /var/www/pavitrani/dist
chown -R ubuntu:www-data /var/www/pavitrani
chmod -R 755 /var/www/pavitrani

# 4. Copy Nginx Site Configuration
echo "--> Applying Nginx site configuration..."
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONF_PATH="$SCRIPT_DIR/pavitrani.com.conf"
if [ -f "$CONF_PATH" ]; then
    cp "$CONF_PATH" /etc/nginx/sites-available/pavitrani.com
else
    echo "Error: pavitrani.com.conf not found at $CONF_PATH"
    exit 1
fi

ln -sf /etc/nginx/sites-available/pavitrani.com /etc/nginx/sites-enabled/
rm -f /etc/nginx/sites-enabled/default || true

nginx -t
systemctl enable nginx
systemctl reload nginx || systemctl restart nginx

# 5. Open HTTP (80) & HTTPS (443) in Oracle Ubuntu iptables safely (preserving Docker rules)
echo "--> Checking iptables INPUT chain for ports 80 and 443..."
for port in 80 443; do
    if ! iptables -C INPUT -p tcp -m state --state NEW -m tcp --dport "$port" -j ACCEPT 2>/dev/null; then
        # Insert before the final REJECT rule if present, otherwise append
        REJECT_LINE=$(iptables -L INPUT --line-numbers -n | awk '/REJECT/{print $1; exit}')
        if [ -n "$REJECT_LINE" ]; then
            iptables -I INPUT "$REJECT_LINE" -p tcp -m state --state NEW -m tcp --dport "$port" -j ACCEPT
        else
            iptables -A INPUT -p tcp -m state --state NEW -m tcp --dport "$port" -j ACCEPT
        fi
        echo "    Opened TCP port $port in iptables."
    else
        echo "    TCP port $port already open in iptables."
    fi
done

if [ -d /etc/iptables ]; then
    iptables-save > /etc/iptables/rules.v4
    echo "--> Saved iptables rules to /etc/iptables/rules.v4"
fi

echo "=========================================================="
echo "  Oracle VPS Setup Complete!"
echo "  Next: Point DNS A records (@ and www) to this VPS IP,"
echo "  then run:"
echo "  sudo certbot --nginx -d pavitrani.com -d www.pavitrani.com --non-interactive --agree-tos -m mayanksinghms777@gmail.com --redirect"
echo "=========================================================="
