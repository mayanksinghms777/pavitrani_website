#!/usr/bin/env bash
# Quick deployment script to build locally and sync dist/ to Oracle Cloud VPS
# Usage: bash oracle/deploy_from_mac.sh [VPS_IP] [SSH_KEY_PATH]

set -e

VPS_IP="${1:-130.210.50.248}"
SSH_KEY="${2:-/Users/mayanksingh/Downloads/ssh-key-2026-12-01.key}"
REMOTE_USER="ubuntu"
REMOTE_DIR="/var/www/pavitrani/dist/"

echo "=========================================================="
echo "  Deploying Pavitrani Jewellers to Oracle Cloud VPS"
echo "  Target: $REMOTE_USER@$VPS_IP:$REMOTE_DIR"
echo "=========================================================="

echo "--> Building production assets with Vite..."
npm run build

echo "--> Uploading dist files to Oracle VPS..."
rsync -avz --delete -e "ssh -i $SSH_KEY" dist/ "$REMOTE_USER@$VPS_IP:$REMOTE_DIR"

echo "--> Reloading Nginx on Oracle VPS..."
ssh -i "$SSH_KEY" "$REMOTE_USER@$VPS_IP" "sudo systemctl reload nginx"

echo "=========================================================="
echo "  Deployment Complete! Live at https://pavitrani.com"
echo "=========================================================="
