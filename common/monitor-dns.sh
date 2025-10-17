#!/bin/bash

# DNS Server Monitoring Script
# Run this to check the health and performance of your DNS server

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${GREEN}==================================${NC}"
echo -e "${GREEN}  DNS Server Status Monitor${NC}"
echo -e "${GREEN}==================================${NC}\n"

# Check if Unbound is running
echo -e "${YELLOW}Service Status:${NC}"
if systemctl is-active --quiet unbound; then
    echo -e "  Unbound: ${GREEN}Running ✓${NC}"
else
    echo -e "  Unbound: ${RED}Not Running ✗${NC}"
    exit 1
fi

# Check DoH server if installed
if systemctl list-units --full -all | grep -q doh-server.service; then
    if systemctl is-active --quiet doh-server; then
        echo -e "  DoH Server: ${GREEN}Running ✓${NC}"
    else
        echo -e "  DoH Server: ${RED}Not Running ✗${NC}"
    fi
fi

# Check Nginx if installed
if command -v nginx &> /dev/null; then
    if systemctl is-active --quiet nginx; then
        echo -e "  Nginx: ${GREEN}Running ✓${NC}"
    else
        echo -e "  Nginx: ${RED}Not Running ✗${NC}"
    fi
fi

# Get uptime
UPTIME=$(systemctl show unbound --property=ActiveEnterTimestamp --value)
echo -e "  Uptime: ${GREEN}${UPTIME}${NC}"

# Memory usage
MEM_USAGE=$(systemctl show unbound --property=MemoryCurrent --value)
MEM_MB=$((MEM_USAGE / 1024 / 1024))
echo -e "  Memory Usage: ${GREEN}${MEM_MB} MB${NC}"

# Check if unbound-control is available
if command -v unbound-control &> /dev/null; then
    echo -e "\n${YELLOW}DNS Statistics:${NC}"
    
    # Get stats
    STATS=$(unbound-control stats_noreset 2>/dev/null)
    
    if [ $? -eq 0 ]; then
        TOTAL_QUERIES=$(echo "$STATS" | grep "total.num.queries=" | cut -d= -f2)
        CACHE_HITS=$(echo "$STATS" | grep "total.num.cachehits=" | cut -d= -f2)
        CACHE_MISS=$(echo "$STATS" | grep "total.num.cachemiss=" | cut -d= -f2)
        
        if [ -n "$TOTAL_QUERIES" ] && [ "$TOTAL_QUERIES" -gt 0 ]; then
            CACHE_HIT_RATE=$(echo "scale=2; $CACHE_HITS * 100 / $TOTAL_QUERIES" | bc 2>/dev/null || echo "N/A")
            
            echo -e "  Total Queries: ${GREEN}${TOTAL_QUERIES}${NC}"
            echo -e "  Cache Hits: ${GREEN}${CACHE_HITS}${NC}"
            echo -e "  Cache Misses: ${GREEN}${CACHE_MISS}${NC}"
            echo -e "  Hit Rate: ${GREEN}${CACHE_HIT_RATE}%${NC}"
        else
            echo -e "  ${YELLOW}No queries processed yet${NC}"
        fi
    else
        echo -e "  ${YELLOW}Unable to retrieve statistics${NC}"
    fi
fi

# Test DNS resolution
echo -e "\n${YELLOW}DNS Resolution Test:${NC}"

test_domain() {
    DOMAIN=$1
    if dig @127.0.0.1 "$DOMAIN" +short +time=2 > /dev/null 2>&1; then
        echo -e "  ${DOMAIN}: ${GREEN}✓${NC}"
    else
        echo -e "  ${DOMAIN}: ${RED}✗${NC}"
    fi
}

test_domain "xbox.com"
test_domain "xboxlive.com"
test_domain "discord.com"
test_domain "microsoft.com"

# Check open connections
echo -e "\n${YELLOW}Network Connections:${NC}"
CONNECTIONS=$(netstat -an 2>/dev/null | grep ":53 " | grep ESTABLISHED | wc -l)
LISTENING=$(netstat -an 2>/dev/null | grep ":53 " | grep LISTEN | wc -l)
echo -e "  Active: ${GREEN}${CONNECTIONS}${NC}"
echo -e "  Listening: ${GREEN}${LISTENING}${NC}"

# Recent logs
echo -e "\n${YELLOW}Recent Logs (last 5):${NC}"
journalctl -u unbound -n 5 --no-pager | sed 's/^/  /'

# Performance tip
echo -e "\n${YELLOW}Performance Tips:${NC}"
if [ -n "$CACHE_HIT_RATE" ] && [ "$CACHE_HIT_RATE" != "N/A" ]; then
    HIT_RATE_NUM=$(echo "$CACHE_HIT_RATE" | cut -d. -f1)
    if [ "$HIT_RATE_NUM" -lt 50 ]; then
        echo -e "  ${RED}Low cache hit rate - consider increasing cache size${NC}"
    else
        echo -e "  ${GREEN}Cache performance is good${NC}"
    fi
fi

echo -e "\n${GREEN}==================================${NC}\n"
