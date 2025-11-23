#!/bin/bash
# Health check script for email server

echo "========================================"
echo "  Email Server Health Check"
echo "========================================"
echo ""

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Source environment
if [ -f .env ]; then
    source .env
fi

DOMAIN=${DOMAIN:-tudiendongnghia.com}
HOSTNAME=${HOSTNAME:-mail.tudiendongnghia.com}

check_service() {
    local service=$1
    local name=$2

    if docker ps | grep -q $service; then
        echo -e "${GREEN}✓${NC} $name is running"
        return 0
    else
        echo -e "${RED}✗${NC} $name is not running"
        return 1
    fi
}

check_port() {
    local port=$1
    local name=$2

    if nc -z localhost $port 2>/dev/null; then
        echo -e "${GREEN}✓${NC} Port $port ($name) is open"
        return 0
    else
        echo -e "${RED}✗${NC} Port $port ($name) is not accessible"
        return 1
    fi
}

echo "1. Checking Docker services..."
check_service "mail-nginx" "Nginx"
check_service "mail-database" "Database"
check_service "mail-redis" "Redis"
check_service "mail-front" "Mail Front-end"
check_service "mail-admin" "Admin Panel"
check_service "mail-smtp" "SMTP Server"
check_service "mail-imap" "IMAP Server"
check_service "mail-antispam" "Antispam"
check_service "mail-antivirus" "Antivirus"
check_service "mail-webmail" "Webmail"
check_service "mail-management-api" "Management API"

echo ""
echo "2. Checking network ports..."
check_port 25 "SMTP"
check_port 80 "HTTP"
check_port 143 "IMAP"
check_port 443 "HTTPS"
check_port 465 "SMTPS"
check_port 587 "Submission"
check_port 993 "IMAPS"

echo ""
echo "3. Checking DNS records..."

# Check A record
A_RECORD=$(dig +short mail.$DOMAIN)
if [ -n "$A_RECORD" ]; then
    echo -e "${GREEN}✓${NC} A record: mail.$DOMAIN → $A_RECORD"
else
    echo -e "${RED}✗${NC} A record not found for mail.$DOMAIN"
fi

# Check MX record
MX_RECORD=$(dig +short $DOMAIN MX)
if [ -n "$MX_RECORD" ]; then
    echo -e "${GREEN}✓${NC} MX record: $MX_RECORD"
else
    echo -e "${RED}✗${NC} MX record not found for $DOMAIN"
fi

# Check SPF record
SPF_RECORD=$(dig +short $DOMAIN TXT | grep "v=spf1")
if [ -n "$SPF_RECORD" ]; then
    echo -e "${GREEN}✓${NC} SPF record found"
else
    echo -e "${YELLOW}⚠${NC} SPF record not found"
fi

# Check DKIM record
DKIM_RECORD=$(dig +short dkim._domainkey.$DOMAIN TXT)
if [ -n "$DKIM_RECORD" ]; then
    echo -e "${GREEN}✓${NC} DKIM record found"
else
    echo -e "${YELLOW}⚠${NC} DKIM record not found"
fi

# Check DMARC record
DMARC_RECORD=$(dig +short _dmarc.$DOMAIN TXT)
if [ -n "$DMARC_RECORD" ]; then
    echo -e "${GREEN}✓${NC} DMARC record found"
else
    echo -e "${YELLOW}⚠${NC} DMARC record not found"
fi

echo ""
echo "4. Checking SSL certificate..."
if docker exec mail-nginx test -f /etc/letsencrypt/live/$HOSTNAME/fullchain.pem; then
    CERT_EXPIRY=$(docker exec mail-nginx openssl x509 -enddate -noout -in /etc/letsencrypt/live/$HOSTNAME/fullchain.pem | cut -d= -f2)
    echo -e "${GREEN}✓${NC} SSL certificate found (expires: $CERT_EXPIRY)"
else
    echo -e "${RED}✗${NC} SSL certificate not found"
fi

echo ""
echo "5. Checking API health..."
API_HEALTH=$(curl -s http://localhost:3000/api/v1/health 2>/dev/null)
if echo $API_HEALTH | grep -q "healthy"; then
    echo -e "${GREEN}✓${NC} Management API is healthy"
else
    echo -e "${RED}✗${NC} Management API is not responding"
fi

echo ""
echo "6. Checking database..."
if docker exec mail-database pg_isready -U ${DB_USER:-mailu} >/dev/null 2>&1; then
    echo -e "${GREEN}✓${NC} Database is ready"
else
    echo -e "${RED}✗${NC} Database is not ready"
fi

echo ""
echo "7. Checking disk space..."
DISK_USAGE=$(df -h / | awk 'NR==2 {print $5}' | sed 's/%//')
if [ $DISK_USAGE -lt 80 ]; then
    echo -e "${GREEN}✓${NC} Disk usage: ${DISK_USAGE}%"
elif [ $DISK_USAGE -lt 90 ]; then
    echo -e "${YELLOW}⚠${NC} Disk usage: ${DISK_USAGE}% (warning)"
else
    echo -e "${RED}✗${NC} Disk usage: ${DISK_USAGE}% (critical)"
fi

echo ""
echo "========================================"
echo "  Health Check Complete"
echo "========================================"
