# DNS over HTTPS (DoH) Solution

> Encrypted DNS server to bypass ISP filtering and geo-restrictions

## 🔐 What This Does

Creates an encrypted DNS-over-HTTPS server that:
- ✅ **Encrypts all DNS queries** - ISP cannot see what you're accessing
- ✅ **Bypasses ISP DNS filtering** - Impossible for ISP to block
- ✅ **Bypasses geo-restrictions** - Access blocked services
- ✅ **Works with all devices** - Xbox, Windows, Android, iOS, browsers
- ✅ **Privacy protection** - Queries hidden from ISP monitoring

## ⚡ Quick Setup

### Prerequisites
- VPS outside your country (e.g., Finland, Germany, Netherlands)
- **Domain name** (can be free from Freenom)
- Root/sudo access to VPS
- 10 minutes

### Installation

1. **Point domain to VPS:**
   - Create DNS A record: `your-domain.com` → `YOUR_VPS_IP`
   - Wait 5-60 minutes for propagation

2. **Upload script to VPS:**
```bash
scp install-doh-server.sh root@YOUR_VPS_IP:/root/
```

3. **SSH into VPS and run:**
```bash
ssh root@YOUR_VPS_IP
cd /root
chmod +x install-doh-server.sh
sudo ./install-doh-server.sh your-domain.com
```

The script will:
- Install Unbound DNS server
- Install DNS-over-HTTPS proxy
- Configure Nginx as HTTPS frontend
- Obtain SSL certificate (Let's Encrypt)
- Configure firewall
- Start all services

4. **Test setup:**
```bash
./test-doh.sh your-domain.com
```

## 📋 What's Included

- **install-doh-server.sh** - Complete DoH installation
  - Installs and configures Unbound DNS
  - Installs DoH proxy server
  - Configures Nginx with SSL
  - Automatic SSL certificate via Let's Encrypt
  - Firewall configuration

- **test-doh.sh** - DoH testing script
  - Tests HTTPS connectivity
  - Tests DoH endpoint
  - Tests DNS resolution via DoH
  - Performance benchmarking

- **doh-setup.md** - Detailed documentation
  - Device configuration guides
  - Advanced optimization
  - Troubleshooting

## 🌐 How It Works

```
Device → Encrypted HTTPS Request → VPS (DoH Server) → DNS Query → Internet
         (ISP sees: "HTTPS traffic")    ↓
                              Unbound DNS resolver
                                       ↓
                              Cloudflare/Google DNS
```

**Key Point**: Your DNS queries are encrypted inside HTTPS, so ISP only sees encrypted traffic to your VPS. They cannot see or block individual DNS queries.

## 🎮 Device Configuration

### Xbox (Standard DNS)
Xbox doesn't support DoH, use standard DNS:
```
Settings → Network → DNS Settings → Manual
Primary DNS: YOUR_VPS_IP
```

### Windows 10/11 (DoH)
```powershell
# PowerShell as Administrator
Add-DnsClientDohServerAddress -ServerAddress "YOUR_VPS_IP" -DohTemplate "https://your-domain.com/dns-query"
```

### Android (DoH)
```
Settings → Network & Internet → Private DNS
Private DNS provider hostname: your-domain.com
```

### iOS/iPhone (DoH)
Install configuration profile (see [doh-setup.md](doh-setup.md))

### Firefox (DoH)
```
Settings → General → Network Settings
Enable DNS over HTTPS
Custom: https://your-domain.com/dns-query
```

### Chrome/Edge (DoH)
```
Settings → Privacy and security → Security
Use secure DNS → Custom
Enter: https://your-domain.com/dns-query
```

## 🔧 Monitoring

Check all services:
```bash
sudo systemctl status unbound doh-server nginx
```

Monitor performance:
```bash
cd /common
./monitor-dns.sh
```

View DoH logs:
```bash
sudo journalctl -u doh-server -f
```

## 🚀 Performance

- **First DoH Query**: 60-120ms
- **Cached Query**: <10ms
- **Encryption Overhead**: 10-20ms
- **Cache Hit Rate**: 70-90%
- **Gaming Impact**: None (direct connection)

## 🔒 Security Features

✅ **TLS 1.2/1.3 encryption** - Modern security  
✅ **DNSSEC validation** - Authentic responses  
✅ **Rate limiting** - DDoS protection  
✅ **Access control** - IP-based restrictions  
✅ **Firewall configured** - UFW automatic setup  
✅ **Auto-renewal SSL** - Let's Encrypt certbot  

## 💰 Cost

### Free Option:
- **VPS**: Oracle Cloud (Forever Free)
- **Domain**: Freenom (.tk, .ml, .ga)
- **SSL**: Let's Encrypt (Free)
- **Total**: $0/month

### Recommended Option:
- **VPS**: Hetzner (€4.15/mo) or Contabo (€3.99/mo)
- **Domain**: Namecheap (~$9/year)
- **SSL**: Let's Encrypt (Free)
- **Total**: ~€4-5/month

## 🆚 Why DoH over Standard DNS?

| Feature | Standard DNS | DoH |
|---------|-------------|-----|
| Bypass geo-blocks | ✅ | ✅ |
| ISP can see queries | ✅ Yes | ❌ No |
| ISP can block | ✅ Easy | ❌ Very hard |
| Encrypted | ❌ | ✅ |
| Privacy | ⚠️ Low | ✅ High |
| Requires domain | ❌ | ✅ |
| Setup complexity | Easy | Moderate |

## 🐛 Troubleshooting

### DoH Not Working

**1. Check SSL certificate:**
```bash
sudo certbot certificates
```

**2. Test DoH endpoint:**
```bash
curl -H 'accept: application/dns-json' 'https://your-domain.com/dns-query?name=test.com'
```

**3. Check services:**
```bash
sudo systemctl status unbound doh-server nginx
```

**4. Check domain DNS:**
```bash
dig your-domain.com
# Should return your VPS IP
```

### Certificate Issues

**Renew certificate:**
```bash
sudo certbot renew --force-renewal
sudo systemctl restart nginx
```

### High Latency

**Check DoH performance:**
```bash
./test-doh.sh your-domain.com
```

**Optimize cache** (see [advanced-setup.md](../common/advanced-setup.md))

## 🎓 Advanced Topics

### Multiple Upstreams
Load balance across DNS providers (see [doh-setup.md](doh-setup.md))

### Cloudflare Proxy
Add extra DDoS protection (see [doh-setup.md](doh-setup.md))

### HTTP/3 Support
Enable QUIC for better performance (see [doh-setup.md](doh-setup.md))

### Custom Routing
Route specific domains differently (see [advanced-setup.md](../common/advanced-setup.md))

## 🆓 Free Domain Options

### Freenom (Free)
- Extensions: .tk, .ml, .ga, .cf, .gq
- Free for 12 months (renewable)
- Website: https://freenom.com

### DuckDNS (Free subdomain)
- Format: yourname.duckdns.org
- Free forever
- Website: https://duckdns.org

### No-IP (Free subdomain)
- Format: yourname.ddns.net
- Free with monthly confirmation
- Website: https://noip.com

## 📚 Documentation

- **[doh-setup.md](doh-setup.md)** - Complete DoH setup guide
- **[Advanced Configuration](../common/advanced-setup.md)** - Optimization
- **[Main README](../README.md)** - Overview

## ❓ FAQ

**Q: Do I need a domain?**  
A: Yes, DoH requires a domain for SSL certificate. You can use free domains from Freenom.

**Q: Can I use a subdomain?**  
A: Yes! Like `dns.yourdomain.com`

**Q: Does Xbox support DoH?**  
A: No, Xbox uses standard DNS. But other devices can use DoH.

**Q: Is DoH slower?**  
A: Slightly (10-20ms overhead), but caching minimizes impact.

**Q: Can ISP block DoH?**  
A: Very difficult. They would need to block all HTTPS traffic to your domain.

**Q: Will this work in China?**  
A: DoH works better than standard DNS, but China has advanced filtering. Results may vary.

## 🔄 Maintenance

### Auto-updates
```bash
# Enable automatic updates
sudo dpkg-reconfigure -plow unattended-upgrades
```

### Certificate renewal
Automatic via certbot, but check:
```bash
sudo systemctl status certbot.timer
```

### Backup
```bash
sudo tar -czf doh-backup.tar.gz /etc/unbound /etc/dns-over-https /etc/nginx/sites-available/doh
```

## 🤝 Support

- Read [doh-setup.md](doh-setup.md) for detailed guides
- Check [advanced-setup.md](../common/advanced-setup.md) for optimization
- Open GitHub issue for problems

---

**Enjoy encrypted, unrestricted DNS! 🔐🌍**

