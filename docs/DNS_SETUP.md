# DNS Configuration Guide

This guide will help you configure DNS records for your corporate email server at **tudiendongnghia.com**.

## Prerequisites

- Access to your domain's DNS management panel
- Your server's public IP address
- DKIM keys (generated during deployment)

## Required DNS Records

### 1. A Record (Mail Server)

Points your mail subdomain to your server.

```
Type: A
Name: mail
Value: YOUR_SERVER_IP
TTL: 3600 (1 hour)
```

**Example:**
```
A    mail    203.0.113.10    3600
```

### 2. MX Record (Mail Exchange)

Tells other mail servers where to deliver emails for your domain.

```
Type: MX
Name: @  (or leave blank for root domain)
Value: mail.tudiendongnghia.com
Priority: 10
TTL: 3600
```

**Example:**
```
MX    @    mail.tudiendongnghia.com    10    3600
```

**Note:** If you have existing MX records (from Gmail, etc.), you must remove them first!

### 3. SPF Record (Sender Policy Framework)

Prevents email spoofing by specifying which servers can send email for your domain.

```
Type: TXT
Name: @  (or leave blank)
Value: v=spf1 mx ip4:YOUR_SERVER_IP ~all
TTL: 3600
```

**Example:**
```
TXT    @    "v=spf1 mx ip4:203.0.113.10 ~all"    3600
```

**SPF Explanation:**
- `v=spf1` - SPF version 1
- `mx` - Allow servers listed in MX records
- `ip4:YOUR_SERVER_IP` - Allow your specific IP
- `~all` - Soft fail for other servers (recommended for testing)
- Change `~all` to `-all` once everything works (hard fail)

### 4. DKIM Record (DomainKeys Identified Mail)

Cryptographically signs your emails to prove they're from you.

```
Type: TXT
Name: dkim._domainkey
Value: (Generated during deployment - see below)
TTL: 3600
```

**To get your DKIM key:**

1. After deploying, run:
   ```bash
   docker exec mail-admin cat /dkim/tudiendongnghia.com.dkim.key
   ```

2. Copy the public key (it will look like):
   ```
   v=DKIM1; k=rsa; p=MIGfMA0GCSqGSIb3DQEBAQUAA4GNADCBiQKBgQC...
   ```

3. Add to DNS:
   ```
   TXT    dkim._domainkey    "v=DKIM1; k=rsa; p=MIGfMA0GCS..."    3600
   ```

**Note:** Some DNS providers require you to split long TXT records into chunks.

### 5. DMARC Record (Domain-based Message Authentication)

Tells receiving servers what to do with emails that fail SPF/DKIM checks.

```
Type: TXT
Name: _dmarc
Value: v=DMARC1; p=quarantine; rua=mailto:postmaster@tudiendongnghia.com; ruf=mailto:postmaster@tudiendongnghia.com; pct=100
TTL: 3600
```

**Example:**
```
TXT    _dmarc    "v=DMARC1; p=quarantine; rua=mailto:postmaster@tudiendongnghia.com"    3600
```

**DMARC Policies:**
- `p=none` - Monitor only (recommended for testing)
- `p=quarantine` - Mark suspicious emails as spam
- `p=reject` - Reject emails that fail checks (use after testing)

**DMARC Explanation:**
- `v=DMARC1` - DMARC version
- `p=quarantine` - Quarantine suspicious emails
- `rua=` - Email for aggregate reports
- `ruf=` - Email for forensic reports
- `pct=100` - Apply policy to 100% of emails

### 6. PTR Record (Reverse DNS) - IMPORTANT!

Maps your IP back to your domain. **Contact your hosting provider** to set this up.

```
Type: PTR
Value: mail.tudiendongnghia.com
```

**Why PTR is critical:**
- Many email servers reject emails from IPs without proper reverse DNS
- This is the #1 reason emails get rejected

**How to set up:**
1. Contact your VPS/server provider
2. Request PTR record for your IP pointing to `mail.tudiendongnghia.com`
3. Verify with: `dig -x YOUR_SERVER_IP`

## Complete DNS Configuration Table

| Record Type | Name | Value | Priority | TTL |
|-------------|------|-------|----------|-----|
| A | mail | YOUR_SERVER_IP | - | 3600 |
| MX | @ | mail.tudiendongnghia.com | 10 | 3600 |
| TXT (SPF) | @ | v=spf1 mx ip4:YOUR_SERVER_IP ~all | - | 3600 |
| TXT (DKIM) | dkim._domainkey | v=DKIM1; k=rsa; p=YOUR_DKIM_KEY | - | 3600 |
| TXT (DMARC) | _dmarc | v=DMARC1; p=quarantine; rua=mailto:postmaster@tudiendongnghia.com | - | 3600 |
| PTR | YOUR_SERVER_IP | mail.tudiendongnghia.com | - | - |

## DNS Provider Examples

### Cloudflare

1. Log in to Cloudflare
2. Select your domain
3. Go to DNS settings
4. Click "Add record"
5. Add each record from the table above
6. **Important:** Set MX and mail A records to "DNS only" (grey cloud)

### GoDaddy

1. Log in to GoDaddy
2. Go to "My Products"
3. Find your domain and click "DNS"
4. Add records as shown above
5. Click "Save" after each record

### Google Domains

1. Log in to Google Domains
2. Select your domain
3. Click "DNS" in the left menu
4. Scroll to "Custom resource records"
5. Add each record

### Namecheap

1. Log in to Namecheap
2. Go to Domain List
3. Click "Manage" on your domain
4. Go to "Advanced DNS"
5. Add each record

## Verification Steps

### 1. Verify A Record
```bash
dig mail.tudiendongnghia.com +short
# Should return: YOUR_SERVER_IP
```

### 2. Verify MX Record
```bash
dig tudiendongnghia.com MX +short
# Should return: 10 mail.tudiendongnghia.com.
```

### 3. Verify SPF Record
```bash
dig tudiendongnghia.com TXT +short
# Should include: "v=spf1 mx ip4:YOUR_SERVER_IP ~all"
```

### 4. Verify DKIM Record
```bash
dig dkim._domainkey.tudiendongnghia.com TXT +short
# Should return your DKIM public key
```

### 5. Verify DMARC Record
```bash
dig _dmarc.tudiendongnghia.com TXT +short
# Should return: "v=DMARC1; p=quarantine; ..."
```

### 6. Verify PTR Record
```bash
dig -x YOUR_SERVER_IP +short
# Should return: mail.tudiendongnghia.com.
```

## Online Testing Tools

Use these tools to verify your email server configuration:

1. **MX Toolbox**: https://mxtoolbox.com/SuperTool.aspx
   - Check MX records, SPF, DKIM, DMARC
   - Test blacklist status

2. **Mail-Tester**: https://www.mail-tester.com/
   - Send a test email to get a score
   - Detailed feedback on configuration

3. **DKIM Validator**: https://dkimvalidator.com/
   - Test DKIM signing

4. **DMARC Analyzer**: https://www.dmarcanalyzer.com/
   - Validate DMARC records

5. **Google Admin Toolbox**: https://toolbox.googleapps.com/apps/checkmx/
   - Check MX records and deliverability

## Common Issues

### Emails going to spam

**Causes:**
- Missing or incorrect SPF/DKIM/DMARC records
- No PTR record
- Server IP on blacklist

**Solutions:**
1. Verify all DNS records
2. Set up PTR record with hosting provider
3. Check blacklist status: https://mxtoolbox.com/blacklists.aspx
4. Start with low email volume to build reputation

### Emails not being received

**Causes:**
- MX record not set or incorrect
- DNS propagation delay (up to 48 hours)
- Port 25 blocked by hosting provider

**Solutions:**
1. Verify MX record points to correct server
2. Wait for DNS propagation (check with dig)
3. Contact hosting provider about port 25

### Cannot send emails

**Causes:**
- Port 25, 465, or 587 blocked
- SPF record issues
- IP reputation problems

**Solutions:**
1. Test ports: `telnet mail.tudiendongnghia.com 25`
2. Verify SPF record
3. Check IP reputation at https://senderscore.org/

## DNS Propagation Time

- **Typical propagation**: 1-4 hours
- **Maximum**: Up to 48 hours
- **Check propagation**: https://www.whatsmydns.net/

**Tip:** Lower TTL values (like 300) before making changes for faster propagation.

## Security Recommendations

1. **Enable DNSSEC** (if your provider supports it)
2. **Use CAA records** to control SSL certificate issuance:
   ```
   CAA    @    0 issue "letsencrypt.org"
   ```

3. **Monitor DNS changes** with services like:
   - https://dnsspy.io/
   - https://securitytrails.com/

## Next Steps

After configuring DNS:

1. ✅ Wait for DNS propagation (1-4 hours)
2. ✅ Verify all records with dig commands
3. ✅ Test with online tools (MXToolbox, Mail-Tester)
4. ✅ Send test emails to Gmail, Outlook, etc.
5. ✅ Monitor DMARC reports
6. ✅ Adjust SPF/DMARC policies based on results

## Need Help?

- Check DNS with: `./scripts/check-dns.sh`
- View server logs: `docker-compose logs -f`
- See troubleshooting guide: [TROUBLESHOOTING.md](TROUBLESHOOTING.md)
