# Quick Start Guide

Get your corporate email server running in 30 minutes!

## Prerequisites

- Linux server (Ubuntu 20.04+ or Debian 11+)
- Root access
- Domain name: **tudiendongnghia.com**
- 2GB RAM minimum
- 20GB disk space
- Public IP address

## Step 1: Install Docker

```bash
# Update system
sudo apt-get update && sudo apt-get upgrade -y

# Install Docker
curl -fsSL https://get.docker.com | sh

# Install Docker Compose
sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose

# Add user to docker group
sudo usermod -aG docker $USER

# Verify installation
docker --version
docker-compose --version
```

## Step 2: Clone Repository

```bash
git clone <repository-url>
cd corp-email-host
```

## Step 3: Configure Environment

```bash
# Copy example configuration
cp .env.example .env

# Edit configuration
nano .env
```

**Required changes in .env:**
```bash
# Your server's public IP
SERVER_IP=YOUR_SERVER_IP_HERE

# Generate secret key
SECRET_KEY=$(openssl rand -base64 32)

# Set secure passwords
DB_PASSWORD=your_secure_db_password
INITIAL_ADMIN_PASSWORD=your_secure_admin_password
API_SECRET=your_secure_api_secret
```

## Step 4: Open Firewall Ports

```bash
# Using UFW
sudo ufw allow 22/tcp    # SSH
sudo ufw allow 25/tcp    # SMTP
sudo ufw allow 80/tcp    # HTTP
sudo ufw allow 143/tcp   # IMAP
sudo ufw allow 443/tcp   # HTTPS
sudo ufw allow 465/tcp   # SMTPS
sudo ufw allow 587/tcp   # Submission
sudo ufw allow 993/tcp   # IMAPS
sudo ufw enable
```

## Step 5: Deploy Email Server

```bash
# Make scripts executable
chmod +x scripts/*.sh

# Run deployment
sudo ./scripts/deploy.sh
```

This will:
- ✅ Check prerequisites
- ✅ Request SSL certificate
- ✅ Start all services
- ✅ Create admin user
- ✅ Generate DKIM keys

**Wait about 5 minutes** for all services to start.

## Step 6: Configure DNS

Get your DNS configuration:
```bash
./scripts/show-dns-config.sh
```

Add these records to your DNS provider:

### Essential Records (Required)

1. **A Record:**
   ```
   Type: A
   Name: mail
   Value: YOUR_SERVER_IP
   ```

2. **MX Record:**
   ```
   Type: MX
   Name: @
   Value: mail.tudiendongnghia.com
   Priority: 10
   ```

3. **SPF Record:**
   ```
   Type: TXT
   Name: @
   Value: v=spf1 mx ip4:YOUR_SERVER_IP ~all
   ```

4. **Get DKIM Key:**
   ```bash
   docker exec mail-admin cat /dkim/tudiendongnghia.com.dkim.key
   ```

   Add to DNS:
   ```
   Type: TXT
   Name: dkim._domainkey
   Value: (paste the output from above)
   ```

5. **DMARC Record:**
   ```
   Type: TXT
   Name: _dmarc
   Value: v=DMARC1; p=quarantine; rua=mailto:postmaster@tudiendongnghia.com
   ```

6. **PTR Record (contact hosting provider):**
   - Request: `YOUR_SERVER_IP` → `mail.tudiendongnghia.com`

**Wait 1-4 hours for DNS propagation.**

## Step 7: Verify DNS

```bash
# Wait a bit, then verify
dig mail.tudiendongnghia.com +short
dig tudiendongnghia.com MX +short
dig tudiendongnghia.com TXT +short
dig dkim._domainkey.tudiendongnghia.com TXT +short
```

## Step 8: Access Your Email Server

### Webmail
```
URL: https://mail.tudiendongnghia.com
Username: admin@tudiendongnghia.com
Password: (from .env INITIAL_ADMIN_PASSWORD)
```

### Admin Panel
```
URL: https://mail.tudiendongnghia.com/admin
Username: admin@tudiendongnghia.com
Password: (from .env INITIAL_ADMIN_PASSWORD)
```

## Step 9: Create Employee Accounts

### Via Admin UI

1. Go to: https://mail.tudiendongnghia.com/admin
2. Click "Users" → "Add User"
3. Fill in:
   - Email: tuananh.founder@tudiendongnghia.com
   - Password: (secure password)
   - Display name: Tuan Anh
   - Quota: 5GB
4. Click "Save"

### Via API

```bash
# Get API token first
TOKEN=$(curl -s -X POST https://mail.tudiendongnghia.com/api/v1/auth/token \
  -H "X-API-Secret: YOUR_API_SECRET" | jq -r '.token')

# Create user
curl -X POST https://mail.tudiendongnghia.com/api/v1/users \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "email": "tuananh.founder@tudiendongnghia.com",
    "password": "SecurePassword123!",
    "display_name": "Tuan Anh",
    "quota": 5368709120
  }'
```

## Step 10: Configure Email Client

**For employees using Thunderbird/Outlook/Apple Mail:**

**Incoming (IMAP):**
- Server: mail.tudiendongnghia.com
- Port: 993
- Security: SSL/TLS
- Username: full email address
- Password: account password

**Outgoing (SMTP):**
- Server: mail.tudiendongnghia.com
- Port: 587 (or 465)
- Security: STARTTLS (or SSL/TLS for 465)
- Username: full email address
- Password: account password
- Authentication: Yes

**Auto-configuration:**
Most modern email clients will auto-detect these settings.

## Step 11: Test Email Delivery

1. **Send test email:**
   - From webmail, send to your Gmail/Outlook
   - Check if it arrives (not in spam)

2. **Check deliverability score:**
   ```
   Send an email to: test@mail-tester.com
   Visit: https://www.mail-tester.com/
   Goal: Score 8/10 or higher
   ```

3. **Verify settings:**
   ```
   https://mxtoolbox.com/SuperTool.aspx
   Enter: tudiendongnghia.com
   Check: MX, SPF, DKIM, DMARC all show green
   ```

## Health Check

```bash
./scripts/health-check.sh
```

Expected output:
```
✓ All services running
✓ All ports open
✓ DNS records configured
✓ SSL certificate valid
✓ Database ready
```

## Common Issues

### Emails going to spam?

1. **Verify SPF, DKIM, DMARC:**
   ```bash
   dig tudiendongnghia.com TXT +short
   dig dkim._domainkey.tudiendongnghia.com TXT +short
   ```

2. **Check PTR record:**
   ```bash
   dig -x YOUR_SERVER_IP +short
   # Should return: mail.tudiendongnghia.com
   ```

3. **Test with Mail-Tester:** https://www.mail-tester.com/

4. **Start slow:** Send 10-20 emails/day initially

### Cannot receive emails?

1. **Check MX record:**
   ```bash
   dig tudiendongnghia.com MX +short
   # Should return: 10 mail.tudiendongnghia.com.
   ```

2. **Verify port 25 is open:**
   ```bash
   telnet mail.tudiendongnghia.com 25
   ```

### SSL certificate error?

```bash
# Renew certificate
docker exec mail-certbot certbot renew
docker-compose restart nginx
```

## Backup & Maintenance

### Manual Backup
```bash
./scripts/backup.sh
```

### Auto Backups
Backups run daily automatically. Find them in `/backups/`

### View Logs
```bash
docker-compose logs -f
```

### Update System
```bash
docker-compose pull
docker-compose up -d
```

## Next Steps

- ✅ Read full documentation: [README.md](README.md)
- ✅ Learn the API: [docs/API.md](docs/API.md)
- ✅ Scaling guide: [docs/SCALING.md](docs/SCALING.md)
- ✅ Troubleshooting: [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md)
- ✅ Set up monitoring
- ✅ Configure automated backups
- ✅ Create email aliases
- ✅ Set up mobile devices

## Security Tips

1. **Change default passwords** immediately
2. **Enable 2FA** for admin account
3. **Regular updates:** `docker-compose pull && docker-compose up -d`
4. **Monitor logs:** `docker-compose logs -f`
5. **Check blacklists:** https://mxtoolbox.com/blacklists.aspx
6. **Backup regularly:** `./scripts/backup.sh`
7. **Firewall rules:** Only open required ports

## Support

- Health check: `./scripts/health-check.sh`
- View DNS config: `./scripts/show-dns-config.sh`
- Documentation: `/docs` folder
- Logs: `docker-compose logs`

---

**Congratulations! Your corporate email server is running! 🎉**

You're now saving $60-720/year per employee compared to Google Workspace or Microsoft 365!
