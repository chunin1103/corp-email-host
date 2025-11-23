# Troubleshooting Guide

Common issues and solutions for the corporate email server.

## Table of Contents

1. [Installation Issues](#installation-issues)
2. [Email Sending Problems](#email-sending-problems)
3. [Email Receiving Problems](#email-receiving-problems)
4. [Login Issues](#login-issues)
5. [SSL/TLS Issues](#ssltls-issues)
6. [Performance Issues](#performance-issues)
7. [Database Issues](#database-issues)

---

## Installation Issues

### Docker Compose fails to start

**Symptoms:**
- Services fail to start
- Port binding errors

**Solutions:**

1. Check if ports are already in use:
   ```bash
   sudo lsof -i :25
   sudo lsof -i :80
   sudo lsof -i :443
   ```

2. Stop conflicting services:
   ```bash
   sudo systemctl stop postfix
   sudo systemctl stop apache2
   sudo systemctl stop nginx
   ```

3. Check Docker logs:
   ```bash
   docker-compose logs
   ```

### Database connection failed

**Symptoms:**
- Admin interface not accessible
- API returns 500 errors

**Solutions:**

1. Check database container:
   ```bash
   docker ps | grep database
   docker logs mail-database
   ```

2. Verify database credentials in `.env`

3. Restart database:
   ```bash
   docker-compose restart database
   ```

4. Wait for database to be ready:
   ```bash
   docker exec mail-database pg_isready -U mailu
   ```

---

## Email Sending Problems

### Emails not being sent

**Symptoms:**
- Emails stuck in queue
- SMTP connection errors

**Diagnostic Steps:**

1. Check SMTP logs:
   ```bash
   docker logs mail-smtp
   ```

2. Verify port 25 is not blocked:
   ```bash
   telnet smtp.gmail.com 25
   ```

3. Check queue:
   ```bash
   docker exec mail-smtp postqueue -p
   ```

**Solutions:**

1. **Port 25 blocked by ISP:**
   - Use submission port (587)
   - Configure email clients to use port 587
   - Contact hosting provider to unblock port 25

2. **DNS issues:**
   - Verify MX record: `dig tudiendongnghia.com MX +short`
   - Check SPF record: `dig tudiendongnghia.com TXT +short`

3. **Flush queue:**
   ```bash
   docker exec mail-smtp postqueue -f
   ```

### Emails going to spam

**Symptoms:**
- Emails delivered to spam folder
- Low sender reputation

**Solutions:**

1. **Configure reverse DNS (PTR):**
   - Contact hosting provider
   - Ensure PTR points to `mail.tudiendongnghia.com`

2. **Verify DKIM signing:**
   ```bash
   # Get DKIM key
   docker exec mail-admin cat /dkim/tudiendongnghia.com.dkim.key

   # Verify DNS record
   dig dkim._domainkey.tudiendongnghia.com TXT +short
   ```

3. **Check SPF alignment:**
   ```bash
   dig tudiendongnghia.com TXT +short | grep spf
   ```

4. **Set up DMARC:**
   ```bash
   dig _dmarc.tudiendongnghia.com TXT +short
   ```

5. **Test email deliverability:**
   - Send test email to: https://www.mail-tester.com/
   - Aim for score of 8/10 or higher

6. **Check blacklists:**
   - https://mxtoolbox.com/blacklists.aspx
   - Request delisting if blacklisted

7. **Start with low volume:**
   - Send 10-20 emails/day initially
   - Gradually increase volume
   - Build sender reputation over 2-4 weeks

### Bounced emails

**Common Bounce Codes:**

- **550 5.7.1**: SPF check failed
  - Solution: Fix SPF record

- **550 5.7.23**: DKIM signature missing
  - Solution: Configure DKIM signing

- **554 5.7.1**: Relay access denied
  - Solution: Check SMTP authentication

---

## Email Receiving Problems

### Not receiving emails

**Diagnostic Steps:**

1. Check MX record:
   ```bash
   dig tudiendongnghia.com MX +short
   ```

2. Test SMTP reception:
   ```bash
   telnet mail.tudiendongnghia.com 25
   EHLO test.com
   MAIL FROM: test@test.com
   RCPT TO: user@tudiendongnghia.com
   ```

3. Check SMTP logs:
   ```bash
   docker logs mail-smtp -f
   ```

**Solutions:**

1. **MX record not configured:**
   - Add MX record pointing to `mail.tudiendongnghia.com`
   - Wait for DNS propagation (1-4 hours)

2. **Port 25 blocked:**
   - Check firewall: `sudo ufw status`
   - Open port: `sudo ufw allow 25/tcp`

3. **Domain not configured:**
   ```bash
   docker exec -it mail-admin flask mailu domain tudiendongnghia.com
   ```

### Spam filtering too aggressive

**Symptoms:**
- Legitimate emails marked as spam
- Emails rejected

**Solutions:**

1. Adjust Rspamd settings:
   ```bash
   # Edit Rspamd config
   nano overrides/rspamd/local.d/actions.conf
   ```

2. Add to local whitelist:
   ```bash
   docker exec mail-antispam rspamc whitelist add sender@domain.com
   ```

3. Check spam scores:
   ```bash
   docker logs mail-antispam
   ```

---

## Login Issues

### Cannot login to webmail

**Symptoms:**
- Invalid username/password
- Login page not loading

**Solutions:**

1. **Verify user exists:**
   ```bash
   docker exec mail-database psql -U mailu -d mailu -c "SELECT email FROM \"user\";"
   ```

2. **Reset password:**
   ```bash
   docker exec -it mail-admin flask mailu password user@tudiendongnghia.com newpassword
   ```

3. **Check user is enabled:**
   ```bash
   docker exec mail-database psql -U mailu -d mailu -c "SELECT email, enabled FROM \"user\";"
   ```

4. **Clear browser cache:**
   - Clear cookies and cache
   - Try incognito mode

### Admin panel not accessible

**Solutions:**

1. Check admin container:
   ```bash
   docker logs mail-admin
   ```

2. Recreate admin user:
   ```bash
   docker exec -it mail-admin flask mailu admin admin tudiendongnghia.com password
   ```

3. Access via IP:
   ```bash
   http://YOUR_SERVER_IP:8080/admin
   ```

---

## SSL/TLS Issues

### Certificate errors

**Symptoms:**
- SSL warning in browser
- Certificate expired

**Solutions:**

1. **Renew certificate:**
   ```bash
   docker exec mail-certbot certbot renew
   docker-compose restart nginx
   ```

2. **Request new certificate:**
   ```bash
   docker run --rm \
     -v $(pwd)/certbot/conf:/etc/letsencrypt \
     -v $(pwd)/certbot/www:/var/www/certbot \
     certbot/certbot certonly --webroot \
     --webroot-path=/var/www/certbot \
     --email admin@tudiendongnghia.com \
     --agree-tos \
     -d mail.tudiendongnghia.com
   ```

3. **Check certificate expiry:**
   ```bash
   docker exec mail-nginx openssl x509 -enddate -noout \
     -in /etc/letsencrypt/live/mail.tudiendongnghia.com/fullchain.pem
   ```

### STARTTLS errors

**Symptoms:**
- Email client cannot connect
- TLS handshake failed

**Solutions:**

1. Verify TLS is enabled:
   ```bash
   openssl s_client -connect mail.tudiendongnghia.com:587 -starttls smtp
   ```

2. Check certificate chain:
   ```bash
   openssl s_client -showcerts -connect mail.tudiendongnghia.com:993
   ```

---

## Performance Issues

### Slow email delivery

**Solutions:**

1. Check system resources:
   ```bash
   docker stats
   ```

2. Increase worker processes (if needed):
   - Edit `docker-compose.yml`
   - Increase container resources

3. Clear old emails:
   ```bash
   # Find large mailboxes
   docker exec mail-imap du -sh /mail/*
   ```

### High CPU usage

**Common Causes:**

1. **ClamAV scanning:**
   - ClamAV is CPU-intensive
   - Consider disabling for small deployments
   - Edit `.env`: `ANTIVIRUS=none`

2. **Rspamd training:**
   - Normal during initial learning
   - CPU usage should decrease over time

3. **Database queries:**
   ```bash
   docker exec mail-database psql -U mailu -d mailu -c "SELECT * FROM pg_stat_activity;"
   ```

### Out of disk space

**Solutions:**

1. Check disk usage:
   ```bash
   df -h
   docker system df
   ```

2. Clean up Docker:
   ```bash
   docker system prune -a
   ```

3. Remove old backups:
   ```bash
   find /backups -type f -mtime +30 -delete
   ```

4. Compress old emails:
   ```bash
   docker exec mail-imap doveadm deduplicate -u user@tudiendongnghia.com
   ```

---

## Database Issues

### Database corruption

**Symptoms:**
- Cannot login
- Data inconsistencies
- Postgres errors

**Solutions:**

1. **Backup first:**
   ```bash
   ./scripts/backup.sh
   ```

2. **Check database integrity:**
   ```bash
   docker exec mail-database pg_dump -U mailu mailu > backup.sql
   ```

3. **Restore from backup:**
   ```bash
   docker exec -i mail-database psql -U mailu mailu < backup.sql
   ```

### Connection pool exhausted

**Symptoms:**
- "Too many connections" error
- API timeouts

**Solutions:**

1. Restart database:
   ```bash
   docker-compose restart database
   ```

2. Increase connection pool:
   - Edit `docker-compose.yml`
   - Add environment variable: `POSTGRES_MAX_CONNECTIONS=200`

---

## General Debugging

### View logs for specific service

```bash
# All logs
docker-compose logs -f

# Specific service
docker logs mail-smtp -f
docker logs mail-imap -f
docker logs mail-admin -f
docker logs mail-antispam -f
```

### Restart specific service

```bash
docker-compose restart smtp
docker-compose restart imap
docker-compose restart admin
```

### Enter container shell

```bash
docker exec -it mail-admin /bin/bash
docker exec -it mail-smtp /bin/bash
```

### Check configuration

```bash
# View environment variables
docker exec mail-admin env | grep MAIL

# Test database connection
docker exec mail-admin flask mailu config-export
```

---

## Getting Help

If you're still stuck:

1. **Check logs:**
   ```bash
   docker-compose logs > debug.log
   ```

2. **Run health check:**
   ```bash
   ./scripts/health-check.sh
   ```

3. **Verify DNS:**
   ```bash
   ./scripts/show-dns-config.sh
   dig mail.tudiendongnghia.com +short
   ```

4. **Test email:**
   - https://www.mail-tester.com/
   - https://mxtoolbox.com/

5. **Check official documentation:**
   - Mailu: https://mailu.io/
   - Postfix: http://www.postfix.org/documentation.html
   - Dovecot: https://doc.dovecot.org/

---

## Common Error Messages

| Error | Cause | Solution |
|-------|-------|----------|
| `Connection refused` | Service not running | Start service with `docker-compose up -d` |
| `Permission denied` | File permissions | Check ownership: `ls -la` |
| `Address already in use` | Port conflict | Find process: `lsof -i :PORT` |
| `No route to host` | Firewall blocking | Check firewall: `sudo ufw status` |
| `Certificate expired` | SSL expired | Renew: `docker exec mail-certbot certbot renew` |
| `Relay access denied` | SMTP auth failed | Check credentials |
| `User unknown` | User doesn't exist | Create user via admin panel |
