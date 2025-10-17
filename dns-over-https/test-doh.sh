#!/bin/bash

# DNS over HTTPS (DoH) Testing Script
# Tests DoH connectivity and performance

if [ $# -eq 0 ]; then
    echo "Usage: $0 <DOMAIN>"
    echo "Example: $0 dns.example.com"
    exit 1
fi

DOMAIN=$1

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  DNS over HTTPS Testing${NC}"
echo -e "${GREEN}========================================${NC}\n"

echo -e "Testing DoH Server: ${YELLOW}${DOMAIN}${NC}\n"

# Check if curl is installed
if ! command -v curl &> /dev/null; then
    echo -e "${RED}Error: 'curl' command not found${NC}"
    echo -e "Install it with: sudo apt-get install curl"
    exit 1
fi

# Test function for DoH
test_doh() {
    local query_domain=$1
    local doh_url="https://${DOMAIN}/dns-query"
    
    echo -n "Testing ${query_domain} via DoH... "
    
    # DoH query using JSON format
    start_time=$(date +%s%N)
    result=$(curl -s -H 'accept: application/dns-json' "${doh_url}?name=${query_domain}&type=A" 2>&1)
    end_time=$(date +%s%N)
    
    # Calculate latency
    latency=$(( (end_time - start_time) / 1000000 ))
    
    if echo "$result" | grep -q "Answer"; then
        # Extract IP address
        ip=$(echo "$result" | grep -o '"data":"[^"]*"' | head -1 | cut -d'"' -f4)
        echo -e "${GREEN}✓ Success${NC} (${latency}ms)"
        echo -e "  → ${ip}"
        return 0
    else
        echo -e "${RED}✗ Failed${NC}"
        return 1
    fi
}

# Test HTTPS connectivity
echo -e "${YELLOW}[1/4] Testing HTTPS connectivity...${NC}"
if curl -s -o /dev/null -w "%{http_code}" "https://${DOMAIN}/health" 2>&1 | grep -q "200\|301\|302"; then
    echo -e "${GREEN}✓ HTTPS endpoint is reachable${NC}\n"
else
    echo -e "${RED}✗ Cannot reach HTTPS endpoint${NC}"
    echo -e "${YELLOW}Check your domain and SSL certificate${NC}\n"
    exit 1
fi

# Test DoH endpoint existence
echo -e "${YELLOW}[2/4] Testing DoH endpoint...${NC}"
status=$(curl -s -o /dev/null -w "%{http_code}" "https://${DOMAIN}/dns-query?name=example.com")
if [ "$status" = "200" ]; then
    echo -e "${GREEN}✓ DoH endpoint is accessible${NC}\n"
else
    echo -e "${RED}✗ DoH endpoint returned status: ${status}${NC}\n"
fi

# Test DNS resolution via DoH
echo -e "${YELLOW}[3/4] Testing DNS resolution via DoH...${NC}"
success=0
total=0

# Test domains
for domain in xbox.com xboxlive.com microsoft.com discord.com google.com; do
    if test_doh $domain; then
        ((success++))
    fi
    ((total++))
    echo
done

# Performance benchmark
echo -e "${YELLOW}[4/4] Performance benchmark (10 queries)...${NC}"
total_time=0
for i in {1..10}; do
    start=$(date +%s%N)
    curl -s -H 'accept: application/dns-json' "https://${DOMAIN}/dns-query?name=xbox.com&type=A" > /dev/null
    end=$(date +%s%N)
    time=$(( (end - start) / 1000000 ))
    total_time=$((total_time + time))
done
avg_time=$((total_time / 10))
echo -e "Average query time: ${GREEN}${avg_time}ms${NC}\n"

# Summary
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  Test Summary${NC}"
echo -e "${GREEN}========================================${NC}"
echo -e "Successful queries: ${GREEN}${success}/${total}${NC}"
echo -e "Average latency: ${GREEN}${avg_time}ms${NC}"

if [ $success -eq $total ]; then
    echo -e "\n${GREEN}✓ All tests passed! Your DoH server is working perfectly.${NC}"
    
    echo -e "\n${YELLOW}Configure your devices:${NC}"
    
    echo -e "\n${BLUE}Windows (PowerShell as Admin):${NC}"
    echo -e "${GREEN}Add-DnsClientDohServerAddress -ServerAddress \"$(dig +short ${DOMAIN} @8.8.8.8 | tail -1)\" -DohTemplate \"https://${DOMAIN}/dns-query\"${NC}"
    
    echo -e "\n${BLUE}Android:${NC}"
    echo -e "Settings → Network → Private DNS: ${GREEN}${DOMAIN}${NC}"
    
    echo -e "\n${BLUE}Firefox:${NC}"
    echo -e "Settings → Network Settings → DNS over HTTPS"
    echo -e "Custom: ${GREEN}https://${DOMAIN}/dns-query${NC}"
    
    echo -e "\n${BLUE}Chrome/Edge:${NC}"
    echo -e "Settings → Privacy → Security → Use secure DNS"
    echo -e "Custom: ${GREEN}https://${DOMAIN}/dns-query${NC}"
    
elif [ $success -gt 0 ]; then
    echo -e "\n${YELLOW}⚠ Some tests failed. DoH is working but may have issues.${NC}"
else
    echo -e "\n${RED}✗ All tests failed. DoH server is not working properly.${NC}"
    echo -e "${YELLOW}Troubleshooting:${NC}"
    echo -e "1. Check if services are running: sudo systemctl status unbound doh-server nginx"
    echo -e "2. Check SSL certificate: sudo certbot certificates"
    echo -e "3. Check logs: sudo journalctl -u doh-server -n 50"
    echo -e "4. Verify DNS record: dig ${DOMAIN}"
fi

echo

