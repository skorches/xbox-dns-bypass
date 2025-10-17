# Standard DNS Bypass Solution

> Simple DNS server to bypass geo-restrictions without encryption

## 🎯 What This Does

Creates a DNS server on your VPS that:
- Bypasses geo-restrictions for Xbox Live, Discord, and gaming services
- Resolves DNS queries from outside your country
- Works with any device that supports custom DNS
- No domain name required

## ⚡ Quick Setup

### Prerequisites
- VPS outside your country (e.g., Finland, Germany, Netherlands)
- Root/sudo access to VPS
- 5 minutes

### Installation

1. **Upload script to VPS:**
```bash
scp install-dns-server.sh root@YOUR_VPS_IP:/root/
```

2. **SSH into VPS and run:**
```bash
ssh root@YOUR_VPS_IP
cd /root
chmod +x install-dns-server.sh
sudo ./install-dns-server.sh
```

3. **Configure Xbox:**
   - Settings → Network → Network Settings
   - Advanced settings → DNS settings
   - Manual
   - Primary DNS: `YOUR_VPS_IP`
   - Secondary DNS: `YOUR_VPS_IP`

4. **Test connection:**
```bash
./test-dns.sh YOUR_VPS_IP
```

## 📋 What's Included

- **install-dns-server.sh** - Automated installation script
  - Installs Unbound DNS server
  - Configures optimal settings for gaming
  - Sets up firewall rules
  - Starts services automatically

- **test-dns.sh** - Connection testing script
  - Tests DNS resolution
  - Checks connectivity
  - Validates setup

## ⚙️ How It Works

```
Your Xbox/Device → DNS Query → Your VPS → Cloudflare/Google DNS → Response
                                ↓
                        Resolved from outside your country
```

**Important**: Only DNS queries go through VPS. Game traffic is direct (no latency impact).

## 🎮 Device Configuration

### Xbox Series X/S / Xbox One
1. Press Xbox button
2. Settings → General → Network Settings
3. Advanced settings
4. DNS settings → Manual
5. Primary DNS: `YOUR_VPS_IP`
6. Secondary DNS: `YOUR_VPS_IP`

### PlayStation
1. Settings → Network → Set Up Internet Connection
2. Custom setup
3. DNS Settings → Manual
4. Primary: `YOUR_VPS_IP`
5. Secondary: `YOUR_VPS_IP`

### Windows
1. Control Panel → Network and Sharing Center
2. Change adapter settings
3. Right-click adapter → Properties
4. IPv4 → Properties
5. Use the following DNS: `YOUR_VPS_IP`

### Android
1. Settings → Wi-Fi
2. Long press your network
3. Modify network → Advanced
4. DNS: `YOUR_VPS_IP`

### iOS
1. Settings → Wi-Fi
2. Tap (i) next to your network
3. Configure DNS → Manual
4. Add Server: `YOUR_VPS_IP`

## 🔧 Monitoring

Check server health:
```bash
cd /common
./monitor-dns.sh
```

View logs:
```bash
sudo journalctl -u unbound -f
```

Check service status:
```bash
sudo systemctl status unbound
```

## 🚀 Performance Tips

1. **Choose closest VPS location** - Lower latency
2. **Increase cache size** - See [advanced-setup.md](../common/advanced-setup.md)
3. **Use fastest upstream DNS** - Test different providers

## 🔒 Security

### Access Control
By default, the server can restrict access to specific IPs. During installation, you can enter your Xbox/home network IP for added security.

To change later, edit:
```bash
sudo nano /etc/unbound/unbound.conf.d/xbox-dns.conf
```

Add:
```
access-control: YOUR_IP/32 allow
```

### Firewall
The installer automatically configures UFW:
- Port 22 (SSH) - Open
- Port 53 (DNS UDP/TCP) - Open
- All other ports - Closed

## 🐛 Troubleshooting

### Xbox Can't Connect

**1. Check DNS service:**
```bash
sudo systemctl status unbound
```

**2. Test DNS locally:**
```bash
dig @127.0.0.1 xbox.com
```

**3. Check firewall:**
```bash
sudo ufw status
```

**4. Check VPS provider firewall:**
- Some providers (AWS, Azure, DigitalOcean) have additional firewalls
- Ensure port 53 (UDP/TCP) is open

### Slow Performance

**1. Test DNS speed:**
```bash
time dig @YOUR_VPS_IP xbox.com
```

**2. Check cache performance:**
```bash
cd /common
./monitor-dns.sh
```

**3. Try closer VPS location**

### Services Still Blocked

**1. Verify Xbox is using your DNS:**
- Xbox → Settings → Network → Advanced settings
- Check DNS servers listed

**2. Restart Xbox to clear DNS cache**

**3. Test DNS resolution:**
```bash
./test-dns.sh YOUR_VPS_IP
```

## 💰 Recommended VPS Providers

### Free Options:
- **Oracle Cloud** - Forever Free tier (2 VMs)

### Paid Options (€3-5/month):
- **Hetzner** - Germany/Finland (€4.15/mo)
- **Contabo** - Germany (€3.99/mo)
- **Vultr** - Multiple locations ($5/mo)
- **Linode** - Multiple locations ($5/mo)

## 📈 Expected Performance

- **First DNS Query**: 50-100ms
- **Cached Query**: <5ms
- **Cache Hit Rate**: 70-90%
- **Gaming Latency**: No impact (direct connection)

## 🔄 Maintenance

### Update System
```bash
sudo apt-get update
sudo apt-get upgrade
sudo systemctl restart unbound
```

### Update Root Hints
```bash
sudo wget https://www.internic.net/domain/named.root -O /var/lib/unbound/root.hints
sudo systemctl restart unbound
```

### Backup Configuration
```bash
sudo tar -czf dns-backup.tar.gz /etc/unbound/unbound.conf.d/
```

## 🆙 Upgrade to DoH

Want encrypted DNS to bypass ISP filtering?

See [DNS over HTTPS](../dns-over-https/) solution.

## 📚 Additional Resources

- [Advanced Configuration](../common/advanced-setup.md)
- [Monitoring Tools](../common/)
- [Main Documentation](../README.md)

## ❓ FAQ

**Q: Do I need a domain?**  
A: No! This solution works with just your VPS IP.

**Q: Can ISP block this?**  
A: Yes, ISP can block standard DNS traffic. For maximum protection, use [DoH](../dns-over-https/).

**Q: Will this work with VPN?**  
A: Yes, you can use both together.

**Q: How much bandwidth does this use?**  
A: Very little. DNS queries are tiny (typically <512 bytes).

## 🤝 Support

- Check [main README](../README.md)
- See [troubleshooting guide](../common/advanced-setup.md)
- Open GitHub issue

---

**Enjoy your unrestricted gaming! 🎮**

