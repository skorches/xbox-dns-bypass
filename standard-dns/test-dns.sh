#!/bin/bash

# DNS Server Testing Script
# Run this from your local machine or Xbox network to test the DNS server

if [ $# -eq 0 ]; then
    echo "Usage: $0 <VPS_IP_ADDRESS>"
    echo "Example: $0 203.0.113.1"
    exit 1
fi

VPS_IP=$1

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}==================================${NC}"
echo -e "${GREEN}  DNS Server Testing${NC}"
echo -e "${GREEN}==================================${NC}\n"

echo -e "Testing DNS Server: ${YELLOW}${VPS_IP}${NC}\n"

# Check if dig is installed
if ! command -v dig &> /dev/null; then
    echo -e "${RED}Error: 'dig' command not found${NC}"
    echo -e "Install it with: sudo apt-get install dnsutils"
    exit 1
fi

# Test function
test_dns() {
    local domain=$1
    echo -n "Testing ${domain}... "
    
    # Try to resolve
    result=$(dig @${VPS_IP} ${domain} +short +time=3 2>&1)
    exit_code=$?
    
    if [ $exit_code -eq 0 ] && [ -n "$result" ]; then
        echo -e "${GREEN}✓ Success${NC}"
        echo "  → ${result}" | head -1
        return 0
    else
        echo -e "${RED}✗ Failed${NC}"
        return 1
    fi
}

# Test connectivity first
echo -e "${YELLOW}[1/3] Testing connectivity...${NC}"
if ping -c 1 -W 2 ${VPS_IP} > /dev/null 2>&1; then
    echo -e "${GREEN}✓ VPS is reachable${NC}\n"
else
    echo -e "${RED}✗ Cannot reach VPS${NC}"
    echo -e "${YELLOW}Check your VPS IP and network connection${NC}\n"
    exit 1
fi

# Test DNS port
echo -e "${YELLOW}[2/3] Testing DNS port...${NC}"
if nc -zvu ${VPS_IP} 53 -w 2 > /dev/null 2>&1; then
    echo -e "${GREEN}✓ Port 53 UDP is open${NC}\n"
else
    echo -e "${YELLOW}Note: UDP port test might show as closed even if working${NC}\n"
fi

# Test DNS resolution
echo -e "${YELLOW}[3/3] Testing DNS resolution...${NC}"
success=0
total=0

# Xbox domains
for domain in xbox.com xboxlive.com microsoft.com discord.com; do
    if test_dns $domain; then
        ((success++))
    fi
    ((total++))
    echo
done

# Summary
echo -e "${GREEN}==================================${NC}"
echo -e "${GREEN}  Test Summary${NC}"
echo -e "${GREEN}==================================${NC}"
echo -e "Successful: ${GREEN}${success}/${total}${NC}"

if [ $success -eq $total ]; then
    echo -e "\n${GREEN}✓ All tests passed! Your DNS server is working correctly.${NC}"
    echo -e "\n${YELLOW}Next steps:${NC}"
    echo -e "1. Configure your Xbox DNS to: ${GREEN}${VPS_IP}${NC}"
    echo -e "2. Restart your Xbox"
    echo -e "3. Test Xbox Live connection"
elif [ $success -gt 0 ]; then
    echo -e "\n${YELLOW}⚠ Some tests failed. DNS is working but may have issues.${NC}"
    echo -e "Check firewall settings on your VPS."
else
    echo -e "\n${RED}✗ All tests failed. DNS server is not working.${NC}"
    echo -e "${YELLOW}Troubleshooting steps:${NC}"
    echo -e "1. Check if Unbound is running: sudo systemctl status unbound"
    echo -e "2. Check firewall: sudo ufw status"
    echo -e "3. Check VPS provider firewall settings"
    echo -e "4. Verify port 53 is open for UDP and TCP"
fi

echo
