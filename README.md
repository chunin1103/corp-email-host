# Corporate Email Hosting Service

A self-hosted, scalable email solution for **tudiendongnghia.com** - eliminating the need for expensive third-party services like Google Workspace.

## Features

- ✅ **Full Email Server**: SMTP, IMAP, POP3 support
- ✅ **Webmail Interface**: Access emails from any browser
- ✅ **Admin Dashboard**: Manage users, domains, and settings
- ✅ **Spam Filtering**: Advanced spam detection with Rspamd
- ✅ **Antivirus**: ClamAV integration for email scanning
- ✅ **SSL/TLS Encryption**: Secure email transmission
- ✅ **Employee Management API**: Scalable user provisioning
- ✅ **Multi-user Support**: Unlimited employee accounts
- ✅ **Custom Domains**: Full control over @tudiendongnghia.com

## Architecture

```
┌─────────────────────────────────────────────────────────┐
│                    Internet                             │
└─────────────────────┬───────────────────────────────────┘
                      │
         ┌────────────▼────────────┐
         │   Reverse Proxy (Nginx) │
         │   SSL/TLS Termination   │
         └────────────┬────────────┘
                      │
    ┌─────────────────┼─────────────────┐
    │                 │                 │
┌───▼────┐      ┌────▼─────┐     ┌────▼─────┐
│ Webmail│      │   SMTP   │     │ IMAP/POP3│
│(Port 80│      │ (Port 25,│     │(Port 143,│
│  443)  │      │  465,587)│     │  993,995)│
└───┬────┘      └────┬─────┘     └────┬─────┘
    │                │                 │
    └────────────────┼─────────────────┘
                     │
         ┌───────────▼────────────┐
         │    Mailu Core Stack    │
         │  - Postfix (SMTP)      │
         │  - Dovecot (IMAP/POP3) │
         │  - Rspamd (Antispam)   │
         │  - ClamAV (Antivirus)  │
         └───────────┬────────────┘
                     │
         ┌───────────▼────────────┐
         │  PostgreSQL Database   │
         │  (User data & config)  │
         └────────────────────────┘
```

## Tech Stack

- **Email Server**: Mailu (Docker-based)
- **SMTP**: Postfix
- **IMAP/POP3**: Dovecot
- **Webmail**: Roundcube
- **Spam Filter**: Rspamd
- **Antivirus**: ClamAV
- **Database**: PostgreSQL
- **Management API**: Node.js + Express
- **Reverse Proxy**: Nginx
- **SSL**: Let's Encrypt

## Quick Start

### Prerequisites

- Linux server (Ubuntu 20.04+ or Debian 11+ recommended)
- Docker & Docker Compose installed
- Domain name (tudiendongnghia.com) with DNS access
- Minimum 2GB RAM, 20GB disk space
- Public IP address
- Ports 25, 80, 143, 443, 465, 587, 993 open

### Installation

1. **Clone the repository**:
   ```bash
   git clone <repository-url>
   cd corp-email-host
   ```

2. **Configure your domain**:
   ```bash
   cp .env.example .env
   nano .env  # Edit with your domain and settings
   ```

3. **Set up DNS records** (see DNS Configuration section below)

4. **Deploy the email server**:
   ```bash
   ./scripts/deploy.sh
   ```

5. **Access admin panel**:
   - URL: https://mail.tudiendongnghia.com/admin
   - Initial admin user: `admin@tudiendongnghia.com`
   - Password: (set during deployment)

6. **Create employee accounts**:
   - Via Admin UI: https://mail.tudiendongnghia.com/admin
   - Via API: See API documentation

## DNS Configuration

Configure these DNS records for **tudiendongnghia.com**:

| Type  | Name | Value | Priority | TTL |
|-------|------|-------|----------|-----|
| A     | mail | YOUR_SERVER_IP | - | 3600 |
| MX    | @    | mail.tudiendongnghia.com | 10 | 3600 |
| TXT   | @    | v=spf1 mx ~all | - | 3600 |
| TXT   | _dmarc | v=DMARC1; p=quarantine; rua=mailto:postmaster@tudiendongnghia.com | - | 3600 |
| TXT   | dkim._domainkey | (Generated during setup) | - | 3600 |

Detailed DNS setup instructions: [docs/DNS_SETUP.md](docs/DNS_SETUP.md)

## Employee Management

### Via Admin UI
1. Login to https://mail.tudiendongnghia.com/admin
2. Navigate to "Users"
3. Click "Add User"
4. Fill in details and save

### Via API
```bash
# Create new employee email
curl -X POST https://mail.tudiendongnghia.com/api/v1/users \
  -H "Authorization: Bearer YOUR_API_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "email": "tuananh.founder@tudiendongnghia.com",
    "password": "secure_password",
    "display_name": "Tuan Anh",
    "quota": "5GB"
  }'
```

API Documentation: [docs/API.md](docs/API.md)

## Email Client Configuration

### For Employees

**Incoming Mail (IMAP)**:
- Server: mail.tudiendongnghia.com
- Port: 993
- Security: SSL/TLS
- Username: full email address
- Password: account password

**Outgoing Mail (SMTP)**:
- Server: mail.tudiendongnghia.com
- Port: 465 or 587
- Security: SSL/TLS
- Username: full email address
- Password: account password
- Authentication: Required

**Webmail Access**:
- URL: https://mail.tudiendongnghia.com

## Scaling

The solution supports:
- **Unlimited users** (limited by server resources)
- **Horizontal scaling** via Docker Swarm or Kubernetes
- **Storage scaling** via network storage (NFS, Ceph)
- **Load balancing** for high-traffic scenarios

See [docs/SCALING.md](docs/SCALING.md) for detailed scaling strategies.

## Monitoring & Maintenance

- **Health checks**: `./scripts/health-check.sh`
- **Backup**: `./scripts/backup.sh` (automated daily backups)
- **Logs**: `docker-compose logs -f`
- **Updates**: `./scripts/update.sh`

## Security Features

- ✅ TLS encryption for all connections
- ✅ DKIM email signing
- ✅ SPF and DMARC validation
- ✅ Spam filtering with Rspamd
- ✅ Virus scanning with ClamAV
- ✅ Fail2ban for brute-force protection
- ✅ Rate limiting
- ✅ Automatic security updates

## Cost Comparison

| Service | Monthly Cost | Annual Cost |
|---------|--------------|-------------|
| Google Workspace | $6/user | $72/user |
| Microsoft 365 | $5/user | $60/user |
| **This Solution** | **$0** | **$0** |

*With 10 employees, you save $600-720/year!*

Server hosting costs: ~$10-20/month (VPS) - still much cheaper!

## Project Structure

```
corp-email-host/
├── docker-compose.yml          # Main Docker configuration
├── mailu.env                   # Mailu configuration
├── nginx/                      # Nginx reverse proxy configs
├── api/                        # Employee management API
│   ├── package.json
│   ├── server.js
│   └── routes/
├── scripts/                    # Deployment & maintenance scripts
│   ├── deploy.sh
│   ├── backup.sh
│   ├── health-check.sh
│   └── update.sh
├── docs/                       # Documentation
│   ├── DNS_SETUP.md
│   ├── API.md
│   ├── TROUBLESHOOTING.md
│   └── SCALING.md
└── README.md
```

## Troubleshooting

See [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md) for common issues and solutions.

## Support & Contributing

- Issues: Report via GitHub Issues
- Documentation: See `/docs` folder
- Updates: Check releases for new features

## License

MIT License - Free for personal and commercial use

---

**Built with ❤️ for tudiendongnghia.com**
