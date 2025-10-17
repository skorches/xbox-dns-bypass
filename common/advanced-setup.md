# Advanced DNS & DoH Setup Guide

## Table of Contents
1. [Performance Tuning](#performance-tuning)
2. [Security Hardening](#security-hardening)
3. [DoH Optimization](#doh-optimization)
4. [Multiple Device Support](#multiple-device-support)
5. [Monitoring & Logging](#monitoring--logging)
6. [Troubleshooting](#troubleshooting)

## Performance Tuning

### Optimize Unbound for Gaming

Edit `/etc/unbound/unbound.conf.d/performance.conf`:
```
server:
    # More threads for better performance
    num-threads: 4
    
    # Larger caches
    msg-cache-size: 256m
    rrset-cache-size: 512m
    key-cache-size: 256m
    
    # Aggressive caching for gaming
    cache-min-ttl: 7200
    cache-max-ttl: 172800
    serve-expired: yes
    serve-expired-ttl: 172800
    
    # Prefetch everything
    prefetch: yes
    prefetch-key: yes
    
    # Better buffer sizes
    so-rcvbuf: 8m
    so-sndbuf: 8m
    so-reuseport: yes
    
    # Optimize fetch policy
    target-fetch-policy: "3 2 1 1 1 1"
```

Restart: `sudo systemctl restart unbound`

### Choose Fastest Upstream DNS

Test DNS servers:
```bash
#!/bin/bash
for server in 1.1.1.1 1.0.0.1 8.8.8.8 8.8.4.4 9.9.9.9 149.112.112.112 208.67.222.222 208.67.220.220; do
    echo -n "$server: "
    time dig @$server xbox.com +short > /dev/null 2>&1
done
```

Update `/etc/unbound/unbound.conf.d/xbox-dns.conf` with fastest servers.

### Geographic Optimization

Best VPS locations for Russia:
1. **Finland** - Lowest latency (~20-40ms)
2. **Sweden** - Very good (~30-50ms)
3. **Estonia** - Good (~30-50ms)
4. **Germany** - Good (~40-60ms)
5. **Netherlands** - Acceptable (~50-70ms)

## Security Hardening

### Restrict Access by IP

Edit `/etc/unbound/unbound.conf.d/acl.conf`:
```
server:
    # Deny all by default
    access-control: 0.0.0.0/0 refuse
    access-control: ::/0 refuse
    
    # Allow localhost
    access-control: 127.0.0.0/8 allow
    access-control: ::1 allow
    
    # Allow your home network
    access-control: YOUR_HOME_IP/32 allow
    access-control: YOUR_HOME_NETWORK/24 allow
```

### Rate Limiting

Prevent abuse:
```
server:
    # Limit queries per second
    ratelimit: 1000
    ratelimit-slabs: 4
    ratelimit-size: 4m
    
    # Per-IP limits
    ip-ratelimit: 100
    ip-ratelimit-slabs: 4
    ip-ratelimit-size: 4m
```

### DNSSEC Validation

Enable for security:
```bash
sudo unbound-anchor -a /var/lib/unbound/root.key

# Add to config
cat >> /etc/unbound/unbound.conf.d/security.conf <<EOF
server:
    auto-trust-anchor-file: "/var/lib/unbound/root.key"
    val-log-level: 2
    harden-below-nxdomain: yes
    harden-referral-path: yes
    harden-algo-downgrade: yes
EOF
```

### Nginx Security (for DoH)

Edit `/etc/nginx/sites-available/doh`:
```nginx
# Add inside server block
# Rate limiting
limit_req_zone $binary_remote_addr zone=doh_limit:10m rate=10r/s;
limit_req zone=doh_limit burst=20;

# Security headers
add_header X-Frame-Options "DENY" always;
add_header X-Content-Type-Options "nosniff" always;
add_header X-XSS-Protection "1; mode=block" always;
add_header Referrer-Policy "no-referrer" always;

# Restrict to DoH endpoint only
location / {
    return 404;
}
```

## DoH Optimization

### HTTP/2 Push

Optimize DoH performance:
```nginx
location /dns-query {
    # Enable HTTP/2 push
    http2_push_preload on;
    
    # Optimize proxy
    proxy_pass http://127.0.0.1:8053/dns-query;
    proxy_http_version 1.1;
    proxy_set_header Connection "";
    
    # Buffer optimization
    proxy_buffering off;
    proxy_request_buffering off;
}
```

### Cloudflare Proxy (Optional)

For additional protection:
1. Add site to Cloudflare
2. Enable "Proxied" mode
3. Set SSL/TLS to "Full (strict)"
4. Benefits:
   - DDoS protection
   - CDN for faster DoH
   - Hides your VPS IP

### Multiple DoH Backends

Load balance across DNS servers:
```nginx
upstream doh_backend {
    least_conn;
    server 127.0.0.1:8053;
    server 127.0.0.1:8054;  # Run second instance
    keepalive 32;
}

location /dns-query {
    proxy_pass http://doh_backend/dns-query;
}
```

## Multiple Device Support

### Support All Home Devices

Allow entire subnet:
```
server:
    access-control: 192.168.1.0/24 allow
    access-control: 10.0.0.0/16 allow
    access-control: 172.16.0.0/12 allow
```

### Per-Device Configuration

Track which devices use DNS:
```bash
# Enable query logging temporarily
sudo nano /etc/unbound/unbound.conf.d/xbox-dns.conf
# Set: log-queries: yes

# Watch queries
sudo journalctl -u unbound -f

# Disable after identifying devices
# Set: log-queries: no
```

### Router Configuration

Configure your router to use your DNS:
1. Router admin panel
2. WAN/Internet settings
3. Custom DNS servers: `YOUR_VPS_IP`
4. Now ALL devices use your DNS automatically

## Monitoring & Logging

### Comprehensive Monitoring Script

```bash
#!/bin/bash
# /usr/local/bin/dns-monitor.sh

# Get statistics
STATS=$(unbound-control stats_noreset)
QUERIES=$(echo "$STATS" | grep "total.num.queries=" | cut -d= -f2)
CACHE_HITS=$(echo "$STATS" | grep "total.num.cachehits=" | cut -d= -f2)
CACHE_MISS=$(echo "$STATS" | grep "total.num.cachemiss=" | cut -d= -f2)

# Calculate hit rate
if [ "$QUERIES" -gt 0 ]; then
    HIT_RATE=$(echo "scale=2; $CACHE_HITS * 100 / $QUERIES" | bc)
else
    HIT_RATE=0
fi

# Send to monitoring service or log
echo "$(date): Queries=$QUERIES, Cache_Hit_Rate=${HIT_RATE}%" >> /var/log/dns-stats.log

# Alert if hit rate is low
if (( $(echo "$HIT_RATE < 50" | bc -l) )); then
    echo "WARNING: Low cache hit rate!" | logger
fi
```

Run via cron every hour:
```bash
0 * * * * /usr/local/bin/dns-monitor.sh
```

### Query Logging (Privacy Warning)

Only enable for debugging:
```
server:
    logfile: "/var/log/unbound/queries.log"
    log-queries: yes
    log-replies: yes
    verbosity: 2
```

Setup log rotation:
```bash
cat > /etc/logrotate.d/unbound-queries <<EOF
/var/log/unbound/queries.log {
    daily
    rotate 3
    compress
    delaycompress
    notifempty
    create 0640 unbound unbound
    postrotate
        systemctl reload unbound
    endscript
}
EOF
```

### Grafana Dashboard (Advanced)

Monitor with Prometheus + Grafana:

1. Install Prometheus Unbound Exporter
2. Configure Prometheus to scrape metrics
3. Import Grafana dashboard

## Troubleshooting

### DNS Resolution Fails

**Check service:**
```bash
sudo systemctl status unbound
sudo journalctl -u unbound -n 50
```

**Test locally:**
```bash
dig @127.0.0.1 xbox.com
```

**Check config:**
```bash
sudo unbound-checkconf
```

**Common issues:**
- Wrong access-control settings
- Firewall blocking
- Upstream DNS unreachable

### DoH Not Working

**Check certificate:**
```bash
sudo certbot certificates
```

**Test DoH endpoint:**
```bash
curl -v https://your-domain.com/dns-query?name=test.com
```

**Check DoH service:**
```bash
sudo systemctl status doh-server
sudo journalctl -u doh-server -n 50
```

**Check Nginx:**
```bash
sudo nginx -t
sudo tail -f /var/log/nginx/error.log
```

### High Latency

**Measure DNS latency:**
```bash
# Test multiple times
for i in {1..10}; do
    time dig @YOUR_VPS_IP xbox.com +short
done
```

**Check cache performance:**
```bash
sudo unbound-control stats | grep cache
```

**Solutions:**
- Move VPS closer to Russia
- Increase cache sizes
- Use faster upstream DNS
- Enable prefetching

### Memory Issues

**Check memory usage:**
```bash
sudo unbound-control stats | grep mem
```

**Reduce if needed:**
```
server:
    msg-cache-size: 50m
    rrset-cache-size: 100m
```

### Certificate Renewal Fails

**Manual renewal:**
```bash
sudo certbot renew --force-renewal
sudo systemctl restart nginx
```

**Check renewal cron:**
```bash
sudo systemctl status certbot.timer
```

**Test renewal:**
```bash
sudo certbot renew --dry-run
```

## Backup & Failover

### Secondary DNS Server

Set up second VPS:
1. Install on VPS #2
2. Configure Xbox with both:
   - Primary: VPS1_IP
   - Secondary: VPS2_IP

### Automated Backup

```bash
#!/bin/bash
# /usr/local/bin/backup-dns-config.sh

BACKUP_DIR="/root/dns-backups"
DATE=$(date +%Y%m%d-%H%M%S)

mkdir -p $BACKUP_DIR

tar -czf $BACKUP_DIR/dns-config-$DATE.tar.gz \
    /etc/unbound/unbound.conf.d/ \
    /etc/dns-over-https/ \
    /etc/nginx/sites-available/doh

# Keep only last 30 backups
ls -t $BACKUP_DIR/*.tar.gz | tail -n +31 | xargs rm -f
```

Run daily: `0 2 * * * /usr/local/bin/backup-dns-config.sh`

### Health Check & Auto-Restart

```bash
#!/bin/bash
# /usr/local/bin/dns-healthcheck.sh

if ! dig @127.0.0.1 google.com +short > /dev/null 2>&1; then
    echo "DNS check failed, restarting services"
    systemctl restart unbound
    systemctl restart doh-server
    
    # Send alert (optional)
    # curl -X POST https://hooks.slack.com/... -d '{"text":"DNS down!"}'
fi
```

Run every 5 minutes: `*/5 * * * * /usr/local/bin/dns-healthcheck.sh`

## Performance Benchmarks

### Expected Performance

**Standard DNS:**
- First query: 50-100ms
- Cached query: <5ms
- Cache hit rate: 70-90%

**DNS over HTTPS:**
- First query: 60-120ms
- Cached query: <10ms
- Additional overhead: 10-20ms

### Benchmark Your Server

```bash
# Install dnsperf
sudo apt-get install -y dnsperf

# Create query file
cat > queries.txt <<EOF
xbox.com A
xboxlive.com A
microsoft.com A
discord.com A
google.com A
EOF

# Run benchmark
dnsperf -s 127.0.0.1 -d queries.txt -l 60
```

## Cost Optimization

### Cheapest Options

**Free Forever:**
- VPS: Oracle Cloud (2 VMs free)
- Domain: Freenom (.tk, .ml, .ga)
- **Total: $0/month**

**Best Value:**
- VPS: Contabo €3.99/month
- Domain: Namecheap $8.88/year
- **Total: ~€4.75/month**

**Premium:**
- VPS: Hetzner €4.15/month
- Domain: Cloudflare $8.57/year
- **Total: ~€4.87/month**

## Updates & Maintenance

### Auto-Update Script

```bash
#!/bin/bash
# /usr/local/bin/update-dns.sh

apt-get update
apt-get upgrade -y unbound nginx certbot

# Restart services
systemctl restart unbound
systemctl restart doh-server 2>/dev/null
systemctl restart nginx 2>/dev/null

# Update root hints
wget -q https://www.internic.net/domain/named.root -O /var/lib/unbound/root.hints

# Renew certificate if needed
certbot renew --quiet

echo "DNS system updated: $(date)" | logger
```

Run monthly: `0 3 1 * * /usr/local/bin/update-dns.sh`

## Additional Resources

- [Unbound Performance Tuning](https://nlnetlabs.nl/documentation/unbound/howto-optimise/)
- [DNS over HTTPS RFC](https://datatracker.ietf.org/doc/html/rfc8484)
- [Nginx Performance](https://nginx.org/en/docs/http/ngx_http_core_module.html)
- [Let's Encrypt Best Practices](https://letsencrypt.org/docs/)
