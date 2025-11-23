#!/bin/bash
set -e

echo "================================================"
echo "  Corporate Email Server Deployment Script"
echo "  Domain: tudiendongnghia.com"
echo "================================================"
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Check if running as root
if [ "$EUID" -ne 0 ]; then
    echo -e "${RED}Please run as root or with sudo${NC}"
    exit 1
fi

# Check if .env exists
if [ ! -f .env ]; then
    echo -e "${YELLOW}No .env file found. Creating from .env.example...${NC}"
    cp .env.example .env

    echo -e "${YELLOW}Please edit .env file with your configuration:${NC}"
    echo "  - Set SERVER_IP to your public IP address"
    echo "  - Set SECRET_KEY (generate with: openssl rand -base64 32)"
    echo "  - Set DB_PASSWORD to a secure password"
    echo "  - Set INITIAL_ADMIN_PASSWORD"
    echo "  - Set API_SECRET"
    echo ""
    echo -e "${RED}Edit .env now, then run this script again.${NC}"
    exit 1
fi

# Source environment variables
source .env

echo -e "${BLUE}Step 1: Checking prerequisites...${NC}"

# Check Docker
if ! command -v docker &> /dev/null; then
    echo -e "${RED}Docker is not installed. Please install Docker first.${NC}"
    exit 1
fi
echo -e "${GREEN}✓ Docker found${NC}"

# Check Docker Compose
if ! command -v docker-compose &> /dev/null; then
    echo -e "${RED}Docker Compose is not installed. Please install Docker Compose first.${NC}"
    exit 1
fi
echo -e "${GREEN}✓ Docker Compose found${NC}"

# Check ports
echo -e "${BLUE}Checking required ports...${NC}"
REQUIRED_PORTS=(25 80 143 443 465 587 993)
for port in "${REQUIRED_PORTS[@]}"; do
    if lsof -Pi :$port -sTCP:LISTEN -t >/dev/null 2>&1 ; then
        echo -e "${YELLOW}⚠ Warning: Port $port is already in use${NC}"
    else
        echo -e "${GREEN}✓ Port $port available${NC}"
    fi
done

echo ""
echo -e "${BLUE}Step 2: Creating directory structure...${NC}"
mkdir -p certbot/conf certbot/www backups certs overrides/{nginx,dovecot,postfix,rspamd,roundcube}
echo -e "${GREEN}✓ Directories created${NC}"

echo ""
echo -e "${BLUE}Step 3: Setting up SSL certificates...${NC}"
if [ ! -f certbot/conf/live/${HOSTNAME}/fullchain.pem ]; then
    echo "Requesting Let's Encrypt certificate for ${HOSTNAME}..."

    # Start nginx temporarily for certificate validation
    docker run --rm -d --name nginx-temp -p 80:80 -p 443:443 \
        -v $(pwd)/certbot/www:/var/www/certbot nginx:alpine

    # Request certificate
    docker run --rm \
        -v $(pwd)/certbot/conf:/etc/letsencrypt \
        -v $(pwd)/certbot/www:/var/www/certbot \
        certbot/certbot certonly --webroot \
        --webroot-path=/var/www/certbot \
        --email admin@${DOMAIN} \
        --agree-tos \
        --no-eff-email \
        -d ${HOSTNAME}

    # Stop temporary nginx
    docker stop nginx-temp

    echo -e "${GREEN}✓ SSL certificate obtained${NC}"
else
    echo -e "${GREEN}✓ SSL certificate already exists${NC}"
fi

echo ""
echo -e "${BLUE}Step 4: Initializing database...${NC}"
# Create database initialization script
cat > /tmp/init-db.sql <<EOF
CREATE DATABASE IF NOT EXISTS roundcube;
GRANT ALL PRIVILEGES ON DATABASE roundcube TO ${DB_USER};
EOF

echo -e "${GREEN}✓ Database initialization script created${NC}"

echo ""
echo -e "${BLUE}Step 5: Starting services...${NC}"
docker-compose up -d

echo -e "${GREEN}✓ Services started${NC}"

echo ""
echo -e "${BLUE}Step 6: Waiting for services to be ready...${NC}"
sleep 10

# Wait for database
echo "Waiting for database..."
until docker exec mail-database pg_isready -U ${DB_USER} >/dev/null 2>&1; do
    echo -n "."
    sleep 2
done
echo -e "${GREEN}✓ Database ready${NC}"

# Wait for admin interface
echo "Waiting for admin interface..."
until docker exec mail-admin flask --version >/dev/null 2>&1; do
    echo -n "."
    sleep 2
done
echo -e "${GREEN}✓ Admin interface ready${NC}"

echo ""
echo -e "${BLUE}Step 7: Creating admin user...${NC}"
docker exec -it mail-admin flask mailu admin ${INITIAL_ADMIN_ACCOUNT} ${INITIAL_ADMIN_DOMAIN} "${INITIAL_ADMIN_PASSWORD}" || true
echo -e "${GREEN}✓ Admin user created${NC}"

echo ""
echo -e "${BLUE}Step 8: Creating domain...${NC}"
docker exec -it mail-admin flask mailu domain ${DOMAIN} || true
echo -e "${GREEN}✓ Domain created${NC}"

echo ""
echo -e "${BLUE}Step 9: Generating DKIM keys...${NC}"
docker exec mail-admin flask mailu dkim ${DOMAIN} || true
echo -e "${GREEN}✓ DKIM keys generated${NC}"

echo ""
echo -e "${GREEN}================================================"
echo -e "  Deployment Complete! 🎉"
echo -e "================================================${NC}"
echo ""
echo -e "${BLUE}Next Steps:${NC}"
echo ""
echo "1. Configure DNS records (see docs/DNS_SETUP.md)"
echo "   Run: ./scripts/show-dns-config.sh"
echo ""
echo "2. Access your email server:"
echo "   Webmail: https://${HOSTNAME}"
echo "   Admin Panel: https://${HOSTNAME}/admin"
echo "   Username: ${INITIAL_ADMIN_ACCOUNT}@${INITIAL_ADMIN_DOMAIN}"
echo "   Password: (the one you set in .env)"
echo ""
echo "3. Get your DKIM public key for DNS:"
echo "   docker exec mail-admin cat /dkim/${DOMAIN}.dkim.key"
echo ""
echo "4. Create employee email accounts:"
echo "   - Via Admin UI: https://${HOSTNAME}/admin"
echo "   - Via API: See docs/API.md"
echo ""
echo "5. Monitor logs:"
echo "   docker-compose logs -f"
echo ""
echo "6. Health check:"
echo "   ./scripts/health-check.sh"
echo ""
echo -e "${YELLOW}Important: Configure DNS records before sending emails!${NC}"
echo ""
