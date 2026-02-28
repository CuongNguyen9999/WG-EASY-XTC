#!/bin/bash

set -e

INSTALL_DIR="/opt/vpn-stack"
COMPOSE_FILE="$INSTALL_DIR/docker-compose.yml"

if [ "$EUID" -ne 0 ]; then
  echo "Run as root."
  exit 1
fi

generate_hash() {
  if ! command -v htpasswd &> /dev/null; then
    apt update
    apt install apache2-utils -y
  fi

  # Generate bcrypt and cut "admin:"
  htpasswd -nbB admin "$1" | cut -d: -f2
}

create_compose() {

cat > $COMPOSE_FILE <<EOF
version: "3.9"

services:
  wg-easy:
    image: ghcr.io/wg-easy/wg-easy
    container_name: wg-easy
    environment:
      WG_HOST: "$WG_HOST"
      PASSWORD_HASH: "$PASSWORD_HASH"
      WG_DEFAULT_DNS: "1.1.1.1"
    volumes:
      - ./wg-data:/etc/wireguard
    expose:
      - "51821"
    ports:
      - "51820:51820/udp"
    restart: unless-stopped
    cap_add:
      - NET_ADMIN
      - SYS_MODULE
    sysctls:
      net.ipv4.ip_forward: 1

  npm:
    image: jc21/nginx-proxy-manager:latest
    container_name: npm
    ports:
      - "80:80"
      - "81:81"
      - "443:443"
    volumes:
      - ./npm-data:/data
      - ./npm-letsencrypt:/etc/letsencrypt
    restart: unless-stopped

networks:
  default:
    name: vpn-network
EOF
}

install_stack() {

  read -p "Enter VPN domain (vpn.domain.com): " WG_HOST
  read -s -p "Enter WireGuard password: " WG_PASS
  echo ""

  if ! command -v docker &> /dev/null; then
    curl -fsSL https://get.docker.com | bash
    systemctl enable docker
    systemctl start docker
  fi

  if ! docker compose version &> /dev/null; then
    apt update
    apt install docker-compose-plugin -y
  fi

  mkdir -p $INSTALL_DIR
  cd $INSTALL_DIR

  RAW_HASH=$(generate_hash "$WG_PASS")
PASSWORD_HASH=$(printf '%s\n' "$RAW_HASH" | sed 's/\$/\$\$/g')

  if [[ ! "$PASSWORD_HASH" =~ ^\$2 ]]; then
    echo "Hash generation failed."
    exit 1
  fi

  create_compose

  docker compose up -d
  echo "Install complete."
}

remove_stack() {

  echo ""
  echo "⚠️  This will completely remove all VPN components."
  echo ""

  read -p "Type YES to confirm full wipe: " CONFIRM
  if [ "$CONFIRM" != "YES" ]; then
    echo "Cancelled."
    exit 0
  fi

  docker rm -f wg-easy npm 2>/dev/null || true

  if [ -d "$INSTALL_DIR" ]; then
    cd $INSTALL_DIR
    docker compose down -v 2>/dev/null || true
  fi

  docker network rm vpn-network 2>/dev/null || true
  docker rmi ghcr.io/wg-easy/wg-easy 2>/dev/null || true
  docker rmi jc21/nginx-proxy-manager 2>/dev/null || true

  rm -rf $INSTALL_DIR

  ufw delete allow 51820/udp 2>/dev/null || true
  ufw delete allow 80 2>/dev/null || true
  ufw delete allow 443 2>/dev/null || true

  sed -i '/net.ipv4.ip_forward=1/d' /etc/sysctl.conf 2>/dev/null || true
  sysctl -p 2>/dev/null || true

  echo "System cleaned."
}

change_wg_password() {

  if [ ! -f "$COMPOSE_FILE" ]; then
    echo "Compose file not found."
    exit 1
  fi

  read -s -p "Enter new WireGuard password: " NEW_PASS
  echo ""

RAW_HASH=$(generate_hash "$NEW_PASS")

# Validate bcrypt format trước khi escape
if [[ ! "$RAW_HASH" =~ ^\$2[aby]\$ ]]; then
  echo "Hash generation failed."
  exit 1
fi

# Escape $ thành $$ để Docker Compose không expand
NEW_HASH=$(printf '%s\n' "$RAW_HASH" | sed 's/\$/\$\$/g')

  cp $COMPOSE_FILE ${COMPOSE_FILE}.backup.$(date +%s)

  WG_HOST=$(grep WG_HOST $COMPOSE_FILE | awk -F'"' '{print $2}')

  PASSWORD_HASH=$NEW_HASH
  


  create_compose

  cd $INSTALL_DIR
  docker compose up -d --force-recreate

  echo "WireGuard password updated."
}

change_npm_password() {

  if ! docker ps | grep -q npm; then
    echo "NPM not running."
    exit 1
  fi

  read -p "Enter NPM admin email: " EMAIL
  read -s -p "Enter new NPM password: " PASS
  echo ""

  docker exec -i npm node /app/scripts/set-password.js "$EMAIL" "$PASS"

  echo "NPM password updated."
}

echo "===== VPN MANAGER ====="
echo "1) Install / Update"
echo "2) Remove EVERYTHING"
echo "3) Change WireGuard Password"
echo "4) Change NPM Admin Password"
echo ""
read -p "Choose (1-4): " OPTION

case $OPTION in
  1) install_stack ;;
  2) remove_stack ;;
  3) change_wg_password ;;
  4) change_npm_password ;;
  *) echo "Invalid option." ;;
esac
