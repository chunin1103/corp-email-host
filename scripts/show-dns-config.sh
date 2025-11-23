#!/bin/bash
# Display DNS configuration for easy copy/paste

if [ -f .env ]; then
    source .env
fi

DOMAIN=${DOMAIN:-tudiendongnghia.com}
HOSTNAME=${HOSTNAME:-mail.tudiendongnghia.com}
SERVER_IP=${SERVER_IP:-YOUR_SERVER_IP}

echo "========================================"
echo "  DNS Configuration for ${DOMAIN}"
echo "========================================"
echo ""
echo "Add these records to your DNS provider:"
echo ""

echo "1. A Record:"
echo "   Type: A"
echo "   Name: mail"
echo "   Value: ${SERVER_IP}"
echo "   TTL: 3600"
echo ""

echo "2. MX Record:"
echo "   Type: MX"
echo "   Name: @"
echo "   Value: ${HOSTNAME}"
echo "   Priority: 10"
echo "   TTL: 3600"
echo ""

echo "3. SPF Record:"
echo "   Type: TXT"
echo "   Name: @"
echo "   Value: v=spf1 mx ip4:${SERVER_IP} ~all"
echo "   TTL: 3600"
echo ""

echo "4. DKIM Record:"
echo "   Type: TXT"
echo "   Name: dkim._domainkey"
echo "   Value: (run command below to get the key)"
echo "   TTL: 3600"
echo ""
echo "   Get DKIM key with:"
echo "   docker exec mail-admin cat /dkim/${DOMAIN}.dkim.key"
echo ""

echo "5. DMARC Record:"
echo "   Type: TXT"
echo "   Name: _dmarc"
echo "   Value: v=DMARC1; p=quarantine; rua=mailto:postmaster@${DOMAIN}"
echo "   TTL: 3600"
echo ""

echo "6. PTR Record (contact your hosting provider):"
echo "   ${SERVER_IP} → ${HOSTNAME}"
echo ""

echo "========================================"
echo "  Verification Commands"
echo "========================================"
echo ""
echo "dig mail.${DOMAIN} +short"
echo "dig ${DOMAIN} MX +short"
echo "dig ${DOMAIN} TXT +short"
echo "dig dkim._domainkey.${DOMAIN} TXT +short"
echo "dig _dmarc.${DOMAIN} TXT +short"
echo "dig -x ${SERVER_IP} +short"
echo ""
