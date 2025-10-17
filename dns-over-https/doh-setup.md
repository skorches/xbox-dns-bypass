# DNS over HTTPS (DoH) Setup Guide

## What is DNS over HTTPS?

DNS over HTTPS (DoH) encrypts DNS queries using HTTPS protocol. This prevents:
- ✅ ISP from seeing which websites you're accessing
- ✅ ISP from blocking or filtering DNS queries
- ✅ Man-in-the-middle DNS attacks
- ✅ DNS hijacking and spoofing

## Why Use DoH?

In countries with DNS filtering (like Russia), ISPs can:
- Block access to certain domains via DNS
- Monitor which sites you visit
- Inject false DNS responses

DoH solves these problems by:
- Encrypting all DNS queries
- Making them look like regular HTTPS traffic
- Preventing ISP inspection and filtering

## Prerequisites

### Required:
- VPS outside your country (e.g., Finland, Germany, Netherlands)
- Domain name (e.g., from Namecheap, Cloudflare, or free from Freenom)
- Root access to VPS

### Domain Setup:
1. Buy a domain or use a free one (e.g., .tk, .ml, .ga from Freenom)
2. Point domain's A record to your VPS IP:
   ```
   Type: A
   Name: @ (or dns, or whatever you want)
   Value: YOUR_VPS_IP
   TTL: 3600
   ```
3. Wait 5-60 minutes for DNS propagation

## Installation

### Step 1: Prepare VPS
```bash
# SSH into your VPS
ssh root@YOUR_VPS_IP

# Update system
apt-get update && apt-get upgrade -y
```

### Step 2: Upload Installation Script
```bash
# On your local machine
cd ~/xbox-dns-bypass
scp install-doh-server.sh root@YOUR_VPS_IP:/root/
```

### Step 3: Run Installation
```bash
# On VPS
cd /root
chmod +x install-doh-server.sh
./install-doh-server.sh your-domain.com
```

The script will:
1. Install Unbound DNS server
2. Install DNS-over-HTTPS proxy
3. Configure Nginx as HTTPS frontend
4. Obtain SSL certificate from Let's Encrypt
5. Configure firewall
6. Start all services

Installation takes ~5-10 minutes.

### Step 4: Verify Installation
```bash
# On VPS
curl -H 'accept: application/dns-json' 'https://your-domain.com/dns-query?name=xbox.com'
```

You should see JSON response with DNS records.

## Device Configuration

### Windows 10/11

#### Method 1: PowerShell (Recommended)
```powershell
# Run PowerShell as Administrator

# Get your VPS IP
$vpsIP = "YOUR_VPS_IP"
$domain = "your-domain.com"

# Add DoH server
Add-DnsClientDohServerAddress -ServerAddress $vpsIP -DohTemplate "https://$domain/dns-query"

# Set DNS server
Set-DnsClientServerAddress -InterfaceIndex (Get-NetAdapter | Select-Object -First 1).ifIndex -ServerAddresses $vpsIP

# Verify
Get-DnsClientDohServerAddress
```

#### Method 2: Settings (Windows 11)
1. Settings → Network & Internet → Properties
2. DNS server assignment → Edit
3. Manual → IPv4 → On
4. Preferred DNS: `YOUR_VPS_IP`
5. DNS over HTTPS: On (automatic template)

### Android

#### Method 1: Private DNS (Android 9+)
1. Settings → Network & Internet → Private DNS
2. Select "Private DNS provider hostname"
3. Enter: `your-domain.com`
4. Save

#### Method 2: App (Older Android)
1. Install "Intra" app from Play Store
2. Open Intra → Configure
3. Select "Custom DNS over HTTPS"
4. Enter: `https://your-domain.com/dns-query`
5. Enable Intra

### iOS/iPhone

Create configuration profile:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>PayloadContent</key>
    <array>
        <dict>
            <key>DNSSettings</key>
            <dict>
                <key>DNSProtocol</key>
                <string>HTTPS</string>
                <key>ServerURL</key>
                <string>https://your-domain.com/dns-query</string>
            </dict>
            <key>PayloadType</key>
            <string>com.apple.dnsSettings.managed</string>
            <key>PayloadIdentifier</key>
            <string>com.example.dns</string>
            <key>PayloadUUID</key>
            <string>1234-5678-90AB-CDEF</string>
            <key>PayloadDisplayName</key>
            <string>Private DNS</string>
            <key>PayloadVersion</key>
            <integer>1</integer>
        </dict>
    </array>
    <key>PayloadType</key>
    <string>Configuration</string>
    <key>PayloadVersion</key>
    <integer>1</integer>
    <key>PayloadIdentifier</key>
    <string>com.example.dns-profile</string>
</dict>
</plist>
```

Save as `dns.mobileconfig` and email to yourself, then open on iPhone.

### macOS

```bash
# Install via networksetup
sudo networksetup -setdnsservers Wi-Fi YOUR_VPS_IP

# Or configure in System Preferences:
# System Preferences → Network → Advanced → DNS
# Add: YOUR_VPS_IP
```

For DoH, use an app like DNSCrypt Proxy or Cloudflare WARP.

### Firefox

1. Settings → General → Network Settings
2. Click "Settings"
3. Enable "Enable DNS over HTTPS"
4. Select "Custom"
5. Enter: `https://your-domain.com/dns-query`
6. Click OK

### Chrome/Edge

1. Settings → Privacy and security → Security
2. Scroll to "Use secure DNS"
3. Enable "With Custom"
4. Enter: `https://your-domain.com/dns-query`

### Xbox (Standard DNS Only)

Xbox doesn't support DoH, use standard DNS:
1. Settings → Network → Network Settings
2. Advanced settings → DNS settings
3. Manual
4. Primary DNS: `YOUR_VPS_IP`
5. Secondary DNS: `YOUR_VPS_IP`

Note: Xbox DNS goes unencrypted, but still bypasses geo-blocks.

## Testing DoH

### Test from Command Line
```bash
# JSON format
curl -H 'accept: application/dns-json' 'https://your-domain.com/dns-query?name=xbox.com&type=A'

# DNS wireformat
curl -H 'content-type: application/dns-message' 'https://your-domain.com/dns-query?dns=...'
```

### Test from Browser
```
https://your-domain.com/dns-query?name=xbox.com&type=A
```

### Use Test Script
```bash
./test-doh.sh your-domain.com
```

## Performance Optimization

### Increase Cache
Edit `/etc/unbound/unbound.conf.d/xbox-dns.conf`:
```
cache-min-ttl: 7200
cache-max-ttl: 172800
msg-cache-size: 256m
rrset-cache-size: 512m
```

### Use Faster Upstream DNS
Test different DNS providers:
```bash
# Cloudflare
time dig @1.1.1.1 xbox.com

# Google
time dig @8.8.8.8 xbox.com

# Quad9
time dig @9.9.9.9 xbox.com
```

Edit forward zone in config to use fastest.

### Enable HTTP/3 (QUIC)
For even better performance (requires newer Nginx):
```nginx
listen 443 quic reuseport;
listen 443 ssl http2;
add_header Alt-Svc 'h3=":443"; ma=86400';
```

## Security Hardening

### Restrict Access
Edit `/etc/unbound/unbound.conf.d/xbox-dns.conf`:
```
access-control: 0.0.0.0/0 refuse
access-control: 127.0.0.0/8 allow
access-control: YOUR_HOME_IP/32 allow
```

### Enable Rate Limiting
```
ratelimit: 1000
ip-ratelimit: 100
```

### Regular Updates
```bash
# Auto-update script
cat > /etc/cron.weekly/update-dns <<'EOF'
#!/bin/bash
apt-get update
apt-get upgrade -y unbound nginx
certbot renew
systemctl restart unbound doh-server nginx
EOF

chmod +x /etc/cron.weekly/update-dns
```

## Monitoring

### Check Service Status
```bash
sudo systemctl status unbound doh-server nginx
```

### View Logs
```bash
# All services
sudo journalctl -u unbound -u doh-server -u nginx -f

# Just DoH server
sudo journalctl -u doh-server -f

# Nginx access log
sudo tail -f /var/log/nginx/access.log
```

### Monitor Performance
```bash
./monitor-dns.sh
```

## Troubleshooting

### DoH Not Working

**Check SSL Certificate:**
```bash
sudo certbot certificates
```

**Check DoH Service:**
```bash
sudo systemctl status doh-server
sudo journalctl -u doh-server -n 50
```

**Check Nginx:**
```bash
sudo nginx -t
sudo systemctl status nginx
```

### Slow Performance

**Check Cache:**
```bash
sudo unbound-control stats | grep cache
```

**Check Latency:**
```bash
time curl -H 'accept: application/dns-json' 'https://your-domain.com/dns-query?name=test.com'
```

### Certificate Issues

**Renew Certificate:**
```bash
sudo certbot renew --force-renewal
sudo systemctl restart nginx
```

**Check Expiry:**
```bash
sudo certbot certificates
```

## Cost Breakdown

### VPS (Required)
- Hetzner: €4.15/month
- Contabo: €3.99/month
- Oracle Cloud: FREE (forever)

### Domain (Required for DoH)
- Namecheap: $8.88/year (.com)
- Cloudflare: $8.57/year (.com)
- Freenom: FREE (.tk, .ml, .ga)

### Total Cost
- **With free options**: $0/month
- **With paid options**: €4-5/month ($5-6/month)

## FAQ

**Q: Do I need a domain?**  
A: Only for DoH. Standard DNS works without a domain.

**Q: Can I use a free domain?**  
A: Yes! Freenom offers free domains (.tk, .ml, .ga).

**Q: Will this work with VPN?**  
A: Yes, you can use DoH with or without VPN.

**Q: Is DoH slower than regular DNS?**  
A: Slightly (5-10ms overhead), but caching minimizes impact.

**Q: Can ISP still block this?**  
A: Very difficult. DoH looks like regular HTTPS traffic.

**Q: Does Xbox support DoH?**  
A: No, Xbox uses standard DNS. But still bypasses geo-blocks.

## Additional Resources

- [DNS over HTTPS (RFC 8484)](https://datatracker.ietf.org/doc/html/rfc8484)
- [Unbound Documentation](https://nlnetlabs.nl/documentation/unbound/)
- [Let's Encrypt Docs](https://letsencrypt.org/docs/)
- [DoH Server GitHub](https://github.com/m13253/dns-over-https)

