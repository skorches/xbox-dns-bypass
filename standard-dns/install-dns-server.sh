#!/bin/bash

# Standard DNS Server Installation Script (without DoH)
# Use this if you don't have a domain or don't need encrypted DNS

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}================================================${NC}"
echo -e "${GREEN}  Standard DNS Server Installation${NC}"
echo -e "${GREEN}================================================${NC}\n"

# Check if running as root
if [ "$EUID" -ne 0 ]; then 
    echo -e "${RED}Please run as root (use sudo)${NC}"
    exit 1
fi

# Get VPS IP address
VPS_IP=$(hostname -I | awk '{print $1}')
echo -e "${YELLOW}Detected VPS IP: ${VPS_IP}${NC}"

# Prompt for Xbox IP (optional, for access control)
read -p "Enter your Xbox/home network IP (or press Enter to allow all): " XBOX_IP

# Update system
echo -e "\n${GREEN}[1/6] Updating system...${NC}"
apt-get update -qq

# Install Unbound
echo -e "${GREEN}[2/6] Installing Unbound DNS server...${NC}"
apt-get install -y unbound unbound-anchor dnsutils ufw

# Backup original config
if [ -f /etc/unbound/unbound.conf ]; then
    cp /etc/unbound/unbound.conf /etc/unbound/unbound.conf.backup
fi

# Download root hints
echo -e "${GREEN}[3/6] Downloading root DNS hints...${NC}"
wget -q https://www.internic.net/domain/named.root -O /var/lib/unbound/root.hints || {
    echo -e "${YELLOW}Could not download root hints, using system defaults${NC}"
}

# Create custom Unbound configuration
echo -e "${GREEN}[4/6] Configuring Unbound DNS server...${NC}"
cat > /etc/unbound/unbound.conf.d/xbox-dns.conf <<EOF
server:
    # Network settings
    interface: 0.0.0.0
    port: 53
    do-ip4: yes
    do-ip6: no
    do-udp: yes
    do-tcp: yes
    
    # Access control
EOF

if [ -n "$XBOX_IP" ]; then
    cat >> /etc/unbound/unbound.conf.d/xbox-dns.conf <<EOF
    access-control: 0.0.0.0/0 refuse
    access-control: 127.0.0.0/8 allow
    access-control: ${XBOX_IP}/32 allow
EOF
else
    cat >> /etc/unbound/unbound.conf.d/xbox-dns.conf <<EOF
    access-control: 0.0.0.0/0 allow
    access-control: 127.0.0.0/8 allow
EOF
fi

cat >> /etc/unbound/unbound.conf.d/xbox-dns.conf <<EOF
    
    # Performance optimization
    num-threads: 2
    msg-cache-slabs: 4
    rrset-cache-slabs: 4
    infra-cache-slabs: 4
    key-cache-slabs: 4
    
    # Cache settings
    cache-min-ttl: 3600
    cache-max-ttl: 86400
    msg-cache-size: 50m
    rrset-cache-size: 100m
    
    # Prefetching
    prefetch: yes
    prefetch-key: yes
    
    # Security
    hide-identity: yes
    hide-version: yes
    harden-glue: yes
    harden-dnssec-stripped: yes
    use-caps-for-id: yes
    
    # Privacy
    minimal-responses: yes
    qname-minimisation: yes
    
    # Performance
    so-rcvbuf: 4m
    so-sndbuf: 4m
    
    # Logging (disable after testing)
    verbosity: 1
    log-queries: no
    log-replies: no
    
    # Root hints
    root-hints: "/var/lib/unbound/root.hints"

# Forward to reliable DNS servers
forward-zone:
    name: "."
    # Cloudflare DNS (fast and reliable)
    forward-addr: 1.1.1.1@53
    forward-addr: 1.0.0.1@53
    # Google DNS (backup)
    forward-addr: 8.8.8.8@53
    forward-addr: 8.8.4.4@53
    # Forward first (don't try to resolve directly)
    forward-first: no

# Xbox Live specific optimizations
local-zone: "xboxlive.com." transparent
local-zone: "xbox.com." transparent
local-zone: "microsoft.com." transparent
local-zone: "discord.com." transparent
EOF

# Configure firewall
echo -e "${GREEN}[5/6] Configuring firewall...${NC}"
ufw --force enable
ufw allow 22/tcp  # SSH
ufw allow 53/tcp  # DNS
ufw allow 53/udp  # DNS
echo -e "${GREEN}Firewall configured${NC}"

# Enable and start Unbound
echo -e "${GREEN}[6/6] Starting Unbound DNS server...${NC}"
systemctl enable unbound
systemctl restart unbound

# Wait a moment for service to start
sleep 2

# Check if service is running
if systemctl is-active --quiet unbound; then
    echo -e "\n${GREEN}================================================${NC}"
    echo -e "${GREEN}  Installation Complete!${NC}"
    echo -e "${GREEN}================================================${NC}\n"
    
    echo -e "${YELLOW}Your DNS Server Details:${NC}"
    echo -e "  DNS Server IP: ${GREEN}${VPS_IP}${NC}"
    echo -e "  Port: ${GREEN}53${NC}"
    
    echo -e "\n${YELLOW}Configure your Xbox:${NC}"
    echo -e "  1. Settings → Network → Network Settings"
    echo -e "  2. Advanced settings → DNS settings"
    echo -e "  3. Manual DNS"
    echo -e "  4. Primary DNS: ${GREEN}${VPS_IP}${NC}"
    echo -e "  5. Secondary DNS: ${GREEN}${VPS_IP}${NC}"
    
    echo -e "\n${YELLOW}Test your DNS server:${NC}"
    echo -e "  dig @${VPS_IP} xbox.com"
    echo -e "  nslookup xbox.com ${VPS_IP}"
    
    echo -e "\n${YELLOW}Service commands:${NC}"
    echo -e "  Status: ${GREEN}sudo systemctl status unbound${NC}"
    echo -e "  Restart: ${GREEN}sudo systemctl restart unbound${NC}"
    echo -e "  Logs: ${GREEN}sudo journalctl -u unbound -f${NC}"
    
    # Test DNS resolution
    echo -e "\n${YELLOW}Testing DNS resolution...${NC}"
    if dig @127.0.0.1 xbox.com +short > /dev/null 2>&1; then
        echo -e "${GREEN}✓ DNS server is working correctly!${NC}"
    else
        echo -e "${RED}✗ DNS test failed, check logs${NC}"
    fi
    
    echo -e "\n${GREEN}Want encrypted DNS (DoH)?${NC}"
    echo -e "Run: ${YELLOW}sudo ./install-doh-server.sh your-domain.com${NC}\n"
    
else
    echo -e "\n${RED}Installation completed but service failed to start${NC}"
    echo -e "${RED}Check logs: sudo journalctl -u unbound -xe${NC}"
    exit 1
fi

echo -e "\n${GREEN}Setup complete! Your Xbox DNS bypass server is ready.${NC}\n"
