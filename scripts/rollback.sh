#!/bin/bash
# scripts/rollback.sh
# Emergency rollback — flips Nginx upstream back to Blue if Green deploy fails
# Usage: ./scripts/rollback.sh <nginx-host> <blue-ip> <green-ip>

set -e

NGINX_HOST=$1
BLUE_IP=$2
GREEN_IP=$3

if [ -z "$NGINX_HOST" ] || [ -z "$BLUE_IP" ] || [ -z "$GREEN_IP" ]; then
  echo "Usage: ./rollback.sh <nginx-host> <blue-ip> <green-ip>"
  exit 1
fi

echo "Rolling back: switching Nginx from Green ($GREEN_IP) to Blue ($BLUE_IP)..."

ssh ubuntu@$NGINX_HOST "
  sudo sed -i 's/$GREEN_IP/$BLUE_IP/g' /etc/nginx/conf.d/symplichain.conf
  sudo nginx -t
  sudo nginx -s reload
  echo 'Rollback complete. Traffic is back on Blue.'
"
