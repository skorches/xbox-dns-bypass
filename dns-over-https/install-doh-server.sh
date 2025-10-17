#!/bin/bash

# DNS over HTTPS (DoH) + Standard DNS Server Installation Script
# This script installs Unbound DNS + DoH proxy for encrypted DNS queries

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${GREEN}================================================================${NC}"
echo -e "${GREEN}  DNS over HTTPS (DoH) + Standard DNS Server Installation${NC}"
echo -e "${GREEN}================================================================${NC}\n"

# Check if running as root
if [ "$EUID" -ne 0 ]; then 
    echo -e "${RED}Please run as root (use sudo)${NC}"
    exit 1
fi

# Get domain name from argument
if [ $# -eq 0 ]; then
    echo -e "${YELLOW}No domain provided. You can:${NC}"
    echo -e "1. Install with domain for DoH: ${GREEN}sudo $0 your-domain.com${NC}"
    echo -e "2. Install without domain (DNS only): ${GREEN}sudo ./install-dns-server.sh${NC}"
    echo ""
    read -p "Enter your domain name (or press Enter to skip DoH): " DOMAIN
    if [ -z "$DOMAIN" ]; then
        echo -e "${YELLOW}Skipping DoH setup. Installing standard DNS only...${NC}"
        echo -e "${YELLOW}Run ./install-dns-server.sh instead for standard DNS${NC}"
        exit 1
    fi
else
    DOMAIN=$1
fi

# Get VPS IP address
VPS_IP=$(hostname -I | awk '{print $1}')
echo -e "${YELLOW}Detected VPS IP: ${VPS_IP}${NC}"
echo -e "${YELLOW}Domain: ${DOMAIN}${NC}\n"

# Verify DNS points to this server
echo -e "${BLUE}Verifying DNS record...${NC}"
DOMAIN_IP=$(dig +short $DOMAIN @8.8.8.8 | tail -1)
if [ "$DOMAIN_IP" != "$VPS_IP" ]; then
    echo -e "${YELLOW}Warning: Domain $DOMAIN points to $DOMAIN_IP but VPS IP is $VPS_IP${NC}"
    echo -e "${YELLOW}Please create an A record: $DOMAIN → $VPS_IP${NC}"
    read -p "Continue anyway? (y/N): " confirm
    if [ "$confirm" != "y" ] && [ "$confirm" != "Y" ]; then
        exit 1
    fi
fi

# Prompt for Xbox IP (optional)
read -p "Enter your Xbox/home network IP (or press Enter to allow all): " CLIENT_IP

# Update system
echo -e "\n${GREEN}[1/8] Updating system...${NC}"
apt-get update -qq
apt-get upgrade -y

# Install dependencies
echo -e "${GREEN}[2/8] Installing dependencies...${NC}"
apt-get install -y unbound unbound-anchor dnsutils ufw nginx certbot python3-certbot-nginx wget curl

# Backup original configs
if [ -f /etc/unbound/unbound.conf ]; then
    cp /etc/unbound/unbound.conf /etc/unbound/unbound.conf.backup
fi

# Download root hints
echo -e "${GREEN}[3/8] Downloading root DNS hints...${NC}"
wget -q https://www.internic.net/domain/named.root -O /var/lib/unbound/root.hints || {
    echo -e "${YELLOW}Could not download root hints, using system defaults${NC}"
}

# Configure Unbound
echo -e "${GREEN}[4/8] Configuring Unbound DNS server...${NC}"
cat > /etc/unbound/unbound.conf.d/xbox-dns.conf <<EOF
server:
    # Network settings
    interface: 127.0.0.1
    interface: ::1
    port: 53
    do-ip4: yes
    do-ip6: yes
    do-udp: yes
    do-tcp: yes
    
    # Access control (only local + specific IPs)
    access-control: 0.0.0.0/0 refuse
    access-control: 127.0.0.0/8 allow
    access-control: ::1 allow
EOF

if [ -n "$CLIENT_IP" ]; then
    echo "    access-control: ${CLIENT_IP}/32 allow" >> /etc/unbound/unbound.conf.d/xbox-dns.conf
fi

cat >> /etc/unbound/unbound.conf.d/xbox-dns.conf <<EOF
    
    # Performance optimization
    num-threads: 4
    msg-cache-slabs: 8
    rrset-cache-slabs: 8
    infra-cache-slabs: 8
    key-cache-slabs: 8
    
    # Cache settings (aggressive for gaming)
    cache-min-ttl: 3600
    cache-max-ttl: 86400
    msg-cache-size: 128m
    rrset-cache-size: 256m
    
    # Prefetching for low latency
    prefetch: yes
    prefetch-key: yes
    serve-expired: yes
    serve-expired-ttl: 86400
    
    # Security
    hide-identity: yes
    hide-version: yes
    harden-glue: yes
    harden-dnssec-stripped: yes
    harden-below-nxdomain: yes
    harden-referral-path: yes
    harden-algo-downgrade: yes
    use-caps-for-id: yes
    
    # Privacy
    minimal-responses: yes
    qname-minimisation: yes
    
    # Performance
    so-rcvbuf: 8m
    so-sndbuf: 8m
    so-reuseport: yes
    
    # Logging
    verbosity: 1
    log-queries: no
    log-replies: no
    
    # Root hints
    root-hints: "/var/lib/unbound/root.hints"

# Forward to fast DNS servers
forward-zone:
    name: "."
    # Cloudflare (fast, privacy-focused)
    forward-addr: 1.1.1.1@53
    forward-addr: 1.0.0.1@53
    forward-addr: 2606:4700:4700::1111@53
    forward-addr: 2606:4700:4700::1001@53
    # Google (reliable backup)
    forward-addr: 8.8.8.8@53
    forward-addr: 8.8.4.4@53
    forward-first: no
EOF

# Install DNS-over-HTTPS proxy
echo -e "${GREEN}[5/8] Installing DNS-over-HTTPS proxy...${NC}"

# Download dns-over-https
DOH_VERSION="2.3.7"
wget -q https://github.com/m13253/dns-over-https/releases/download/v${DOH_VERSION}/dns-over-https_${DOH_VERSION}_linux_amd64.tar.gz -O /tmp/doh.tar.gz || {
    echo -e "${RED}Failed to download DoH proxy${NC}"
    exit 1
}

cd /tmp
tar -xzf doh.tar.gz
cp dns-over-https/doh-server/doh-server /usr/local/bin/
chmod +x /usr/local/bin/doh-server
rm -rf dns-over-https doh.tar.gz
cd -

# Create DoH configuration
mkdir -p /etc/dns-over-https
cat > /etc/dns-over-https/doh-server.conf <<EOF
listen = [
    "127.0.0.1:8053",
    "[::1]:8053",
]

path = "/dns-query"
upstream = [
    "127.0.0.1:53",
]

timeout = 10
tries = 3
verbose = false

[upstream.0]
    upstream_type = "udp"
    upstream_google = ""
    upstream_ietf = ""
EOF

# Create systemd service for DoH
cat > /etc/systemd/system/doh-server.service <<EOF
[Unit]
Description=DNS over HTTPS Server
After=network.target unbound.service
Requires=unbound.service

[Service]
Type=simple
ExecStart=/usr/local/bin/doh-server -conf /etc/dns-over-https/doh-server.conf
Restart=always
RestartSec=3
User=nobody
Group=nogroup

[Install]
WantedBy=multi-user.target
EOF

# Configure Nginx for DoH
echo -e "${GREEN}[6/8] Configuring Nginx for DoH...${NC}"
cat > /etc/nginx/sites-available/doh <<EOF
server {
    listen 80;
    listen [::]:80;
    server_name ${DOMAIN};

    location / {
        return 301 https://\$server_name\$request_uri;
    }

    location /.well-known/acme-challenge/ {
        root /var/www/html;
    }
}

server {
    listen 443 ssl http2;
    listen [::]:443 ssl http2;
    server_name ${DOMAIN};

    # SSL certificates (will be configured by certbot)
    ssl_certificate /etc/letsencrypt/live/${DOMAIN}/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/${DOMAIN}/privkey.pem;
    
    # SSL optimization
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers HIGH:!aNULL:!MD5;
    ssl_prefer_server_ciphers on;
    ssl_session_cache shared:SSL:10m;
    ssl_session_timeout 10m;

    # DoH endpoint
    location /dns-query {
        proxy_pass http://127.0.0.1:8053/dns-query;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        
        # CORS headers for DoH clients
        add_header Access-Control-Allow-Origin * always;
        add_header Access-Control-Allow-Methods "GET, POST, OPTIONS" always;
        add_header Access-Control-Allow-Headers "Content-Type" always;
        
        # Handle preflight requests
        if (\$request_method = 'OPTIONS') {
            return 204;
        }
    }

    # Health check endpoint
    location /health {
        return 200 "OK";
        add_header Content-Type text/plain;
    }
}
EOF

# Enable nginx site
ln -sf /etc/nginx/sites-available/doh /etc/nginx/sites-enabled/
rm -f /etc/nginx/sites-enabled/default

# Test nginx config
nginx -t

# Get SSL certificate
echo -e "${GREEN}[7/8] Obtaining SSL certificate...${NC}"
certbot --nginx -d ${DOMAIN} --non-interactive --agree-tos --register-unsafely-without-email --redirect

# Configure firewall
echo -e "${GREEN}[8/8] Configuring firewall...${NC}"
ufw --force enable
ufw allow 22/tcp   # SSH
ufw allow 53/tcp   # DNS
ufw allow 53/udp   # DNS
ufw allow 80/tcp   # HTTP (for certbot renewal)
ufw allow 443/tcp  # HTTPS (DoH)
ufw allow 853/tcp  # DoT (DNS over TLS)

# Enable and start services
systemctl enable unbound
systemctl enable doh-server
systemctl enable nginx
systemctl restart unbound
sleep 2
systemctl start doh-server
systemctl restart nginx

# Check if services are running
echo -e "\n${BLUE}Checking services...${NC}"
services_ok=true

if systemctl is-active --quiet unbound; then
    echo -e "  Unbound: ${GREEN}✓ Running${NC}"
else
    echo -e "  Unbound: ${RED}✗ Failed${NC}"
    services_ok=false
fi

if systemctl is-active --quiet doh-server; then
    echo -e "  DoH Server: ${GREEN}✓ Running${NC}"
else
    echo -e "  DoH Server: ${RED}✗ Failed${NC}"
    services_ok=false
fi

if systemctl is-active --quiet nginx; then
    echo -e "  Nginx: ${GREEN}✓ Running${NC}"
else
    echo -e "  Nginx: ${RED}✗ Failed${NC}"
    services_ok=false
fi

if [ "$services_ok" = true ]; then
    echo -e "\n${GREEN}================================================================${NC}"
    echo -e "${GREEN}  Installation Complete!${NC}"
    echo -e "${GREEN}================================================================${NC}\n"
    
    echo -e "${YELLOW}Your DNS Server Details:${NC}"
    echo -e "  Standard DNS: ${GREEN}${VPS_IP}:53${NC}"
    echo -e "  DNS over HTTPS: ${GREEN}https://${DOMAIN}/dns-query${NC}"
    echo -e "  DNS over TLS: ${GREEN}${DOMAIN}:853${NC} (configure separately)"
    
    echo -e "\n${YELLOW}Configure Devices:${NC}"
    echo -e "${BLUE}Xbox (Standard DNS):${NC}"
    echo -e "  Settings → Network → DNS Settings → Manual"
    echo -e "  Primary DNS: ${GREEN}${VPS_IP}${NC}"
    
    echo -e "\n${BLUE}Windows 10/11 (DoH):${NC}"
    echo -e "  PowerShell (Admin):"
    echo -e "  ${GREEN}Add-DnsClientDohServerAddress -ServerAddress \"${VPS_IP}\" -DohTemplate \"https://${DOMAIN}/dns-query\"${NC}"
    
    echo -e "\n${BLUE}Android (DoH):${NC}"
    echo -e "  Settings → Network → Private DNS"
    echo -e "  Hostname: ${GREEN}${DOMAIN}${NC}"
    
    echo -e "\n${BLUE}Firefox/Chrome (DoH):${NC}"
    echo -e "  DNS over HTTPS: ${GREEN}https://${DOMAIN}/dns-query${NC}"
    
    echo -e "\n${YELLOW}Test Your Setup:${NC}"
    echo -e "  Standard DNS: ${GREEN}dig @${VPS_IP} xbox.com${NC}"
    echo -e "  DoH: ${GREEN}curl -H 'accept: application/dns-json' 'https://${DOMAIN}/dns-query?name=xbox.com'${NC}"
    
    echo -e "\n${YELLOW}Service Management:${NC}"
    echo -e "  Status: ${GREEN}sudo systemctl status unbound doh-server nginx${NC}"
    echo -e "  Restart: ${GREEN}sudo systemctl restart unbound doh-server nginx${NC}"
    echo -e "  Logs: ${GREEN}sudo journalctl -u unbound -u doh-server -f${NC}"
    
    echo -e "\n${GREEN}✓ Your encrypted DNS bypass server is ready!${NC}\n"
    
    # Test DoH
    echo -e "${BLUE}Testing DoH endpoint...${NC}"
    if curl -s -H 'accept: application/dns-json' "https://${DOMAIN}/dns-query?name=xbox.com" | grep -q "Answer"; then
        echo -e "${GREEN}✓ DoH is working correctly!${NC}\n"
    else
        echo -e "${YELLOW}⚠ DoH test inconclusive, but may still work${NC}\n"
    fi
    
else
    echo -e "\n${RED}Installation completed but some services failed to start${NC}"
    echo -e "${RED}Check logs: sudo journalctl -xe${NC}"
    exit 1
fi

