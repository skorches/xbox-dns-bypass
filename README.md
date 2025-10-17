# Xbox DNS Bypass Solution

> Bypass geo-restrictions and ISP DNS blocking for Xbox and gaming services

## 🎯 Overview

This repository provides two solutions to bypass DNS-based geo-restrictions and ISP filtering:

1. **[Standard DNS](/standard-dns)** - Simple DNS server bypass (no domain required)
2. **[DNS over HTTPS (DoH)](/dns-over-https)** - Encrypted DNS with ISP blocking bypass (requires domain)

Perfect for bypassing regional blocks in Russia and other countries with DNS filtering.

## 📁 Repository Structure

```
xbox-dns-bypass/
├── standard-dns/           # Simple DNS bypass solution
│   ├── install-dns-server.sh
│   ├── test-dns.sh
│   └── README.md
├── dns-over-https/         # Encrypted DoH solution
│   ├── install-doh-server.sh
│   ├── test-doh.sh
│   ├── doh-setup.md
│   └── README.md
├── common/                 # Shared tools and docs
│   ├── monitor-dns.sh
│   ├── xbox-dns-list.txt
│   └── advanced-setup.md
├── README.md               # This file
└── quick-start.md          # Quick start guide
```

## 🚀 Quick Start

### Choose Your Solution:

#### Option 1: Standard DNS (Simplest)
✅ No domain required  
✅ 5-minute setup  
✅ Works with Xbox  
✅ Bypasses geo-restrictions  

```bash
cd standard-dns
./install-dns-server.sh
```

#### Option 2: DNS over HTTPS (Most Secure)
✅ Encrypted DNS queries  
✅ Bypasses ISP DNS filtering  
✅ ISP cannot see what you access  
✅ Works with all devices  
⚠️ Requires a domain name  

```bash
cd dns-over-https
./install-doh-server.sh your-domain.com
```

## 📊 Feature Comparison

| Feature | Standard DNS | DNS over HTTPS |
|---------|-------------|----------------|
| **Bypass geo-restrictions** | ✅ Yes | ✅ Yes |
| **Bypass ISP DNS filtering** | ⚠️ Partial | ✅ Yes |
| **Encrypted queries** | ❌ No | ✅ Yes |
| **ISP can see queries** | ✅ Yes | ❌ No |
| **Domain required** | ❌ No | ✅ Yes |
| **Xbox support** | ✅ Native | ✅ Native |
| **Windows/Android/iOS** | ✅ Yes | ✅ Yes + DoH |
| **Setup time** | 5 min | 10 min |
| **Difficulty** | Easy | Moderate |

## 🎮 Supported Devices

- **Xbox Series X/S** - Settings → Network → DNS
- **Xbox One** - Settings → Network → DNS
- **PlayStation** - Settings → Network → DNS
- **Windows 10/11** - DoH native support
- **Android** - Private DNS with DoH
- **iOS/iPhone** - Configuration profiles
- **PC Games** - Any device can use DNS
- **Smart TVs** - Netflix, YouTube, etc.

## 💰 Cost

### Free Option (Standard DNS):
- **VPS**: Oracle Cloud (Free Forever)
- **Total**: $0/month

### Cheap Option (DoH):
- **VPS**: Hetzner/Contabo (~€4/month)
- **Domain**: Freenom (.tk, .ml - Free) or Namecheap (~$9/year)
- **Total**: ~€4-5/month

## 🌍 Recommended VPS Locations

For users in Russia:
1. **Finland** - Lowest latency (~20-40ms)
2. **Sweden** - Very good (~30-50ms)
3. **Estonia** - Good (~30-50ms)
4. **Germany** - Good (~40-60ms)
5. **Netherlands** - Acceptable (~50-70ms)

## 📖 Documentation

- **[Quick Start Guide](quick-start.md)** - Get started in 5 minutes
- **[Standard DNS Setup](standard-dns/README.md)** - Simple DNS bypass
- **[DoH Setup Guide](dns-over-https/README.md)** - Encrypted DNS
- **[Advanced Configuration](common/advanced-setup.md)** - Optimization & troubleshooting

## 🔧 Common Tools

Located in `/common/`:
- **monitor-dns.sh** - Monitor server health and performance
- **xbox-dns-list.txt** - List of gaming domains
- **advanced-setup.md** - Performance tuning and security

## ❓ FAQ

**Q: Which solution should I choose?**  
A: If your ISP blocks DNS queries or you want maximum privacy, use DoH. For simple geo-restriction bypass, use Standard DNS.

**Q: Will this slow down my gaming?**  
A: No. Only DNS lookups go through your VPS (adds 10-50ms once per session). Game traffic is direct.

**Q: Is this legal?**  
A: Yes. You're using your own VPS to resolve DNS queries. This is a legitimate use case.

**Q: Can ISP still block this?**  
A: Standard DNS can be blocked. DoH is very difficult to block as it looks like regular HTTPS traffic.

**Q: Do I need a VPN?**  
A: No. This solution is often better than VPN for gaming because it doesn't route game traffic through VPS.

**Q: Can I use this for other services besides Xbox?**  
A: Yes! It works for any device or service that uses DNS (which is everything on the internet).

## 🔒 Security & Privacy

### Standard DNS:
- ⚠️ DNS queries visible to ISP
- ✅ Queries resolved outside your country
- ✅ DNSSEC validation
- ✅ Rate limiting protection

### DNS over HTTPS:
- ✅ Encrypted DNS queries (ISP cannot see)
- ✅ Queries resolved outside your country
- ✅ DNSSEC validation
- ✅ TLS/SSL encryption
- ✅ Protection against DNS spoofing
- ✅ Rate limiting protection

## 🚦 How It Works

### Standard DNS Flow:
```
Xbox → DNS Query → Your VPS → Authoritative DNS → Response → Xbox
Xbox → Game Traffic → Direct to Game Server (no VPS)
```

### DoH Flow:
```
Device → Encrypted HTTPS Request → Your VPS → DNS Query → Response → Device
(ISP sees: "HTTPS traffic to your VPS" - cannot see DNS content)
Device → Game Traffic → Direct to Game Server (no VPS)
```

## 🛠️ System Requirements

### VPS Requirements:
- **OS**: Ubuntu 20.04+ or Debian 10+
- **RAM**: 512MB minimum, 1GB recommended
- **Storage**: 10GB
- **Network**: Unlimited or 1TB+ bandwidth

### For DoH (additional):
- **Domain name** (can be free)
- **SSL certificate** (auto-installed via Let's Encrypt)

## 📈 Performance

- **DNS Query Latency**: 10-50ms (one-time per domain)
- **Gaming Performance**: No impact (direct connection)
- **Cache Hit Rate**: 70-90% (subsequent queries instant)
- **DoH Overhead**: Additional 10-20ms for encryption

## 🤝 Contributing

Contributions are welcome! Feel free to:
- Report issues
- Suggest improvements
- Submit pull requests
- Share your experience

## 📄 License

MIT License - Free to use and modify

## ⚠️ Disclaimer

This tool is for educational purposes and to access services you have legitimate rights to use. Users are responsible for complying with their local laws and terms of service.

## 🌟 Show Your Support

If this helped you access Xbox Live and gaming services:
- ⭐ Star this repository
- 🔄 Share with others facing similar issues
- 💬 Report your success or issues

## 📞 Support

- **Documentation**: Check README files in each directory
- **Issues**: Open a GitHub issue
- **Discussions**: Use GitHub Discussions for questions

---

**Made with ❤️ for gamers worldwide who just want to play their games**

🎮 Happy Gaming! 🎮
