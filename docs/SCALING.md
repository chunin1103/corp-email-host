# Scaling Guide

How to scale your corporate email server as your organization grows.

## Table of Contents

1. [When to Scale](#when-to-scale)
2. [Vertical Scaling](#vertical-scaling)
3. [Horizontal Scaling](#horizontal-scaling)
4. [Storage Scaling](#storage-scaling)
5. [Load Balancing](#load-balancing)
6. [High Availability](#high-availability)

---

## When to Scale

### Performance Indicators

Scale when you notice:

- **High CPU usage** (>80% sustained)
- **Memory exhaustion** (OOM errors)
- **Slow email delivery** (queue backlog)
- **Disk space running low** (<20% free)
- **Database connection timeouts**
- **API response times** (>500ms)

### User Thresholds

| Users | Recommended Server | RAM | CPU | Storage |
|-------|-------------------|-----|-----|---------|
| 1-10 | Small VPS | 2GB | 1 core | 20GB |
| 10-50 | Medium VPS | 4GB | 2 cores | 50GB |
| 50-200 | Large VPS | 8GB | 4 cores | 100GB |
| 200-500 | Dedicated Server | 16GB | 8 cores | 250GB |
| 500+ | Multi-server | 32GB+ | 16+ cores | 500GB+ |

---

## Vertical Scaling

Easiest option: upgrade your server resources.

### 1. Increase Server Resources

**AWS EC2:**
```bash
# Stop instance
aws ec2 stop-instances --instance-ids i-xxxxx

# Change instance type
aws ec2 modify-instance-attribute \
  --instance-id i-xxxxx \
  --instance-type t3.large

# Start instance
aws ec2 start-instances --instance-ids i-xxxxx
```

**DigitalOcean:**
```bash
# Via web interface or API
doctl compute droplet resize DROPLET_ID --size s-4vcpu-8gb
```

### 2. Adjust Docker Resource Limits

Edit `docker-compose.yml`:

```yaml
services:
  smtp:
    deploy:
      resources:
        limits:
          cpus: '2.0'
          memory: 2G
        reservations:
          cpus: '1.0'
          memory: 1G

  antivirus:
    deploy:
      resources:
        limits:
          cpus: '1.0'
          memory: 2G  # ClamAV needs RAM
```

### 3. Optimize PostgreSQL

```yaml
database:
  environment:
    - POSTGRES_MAX_CONNECTIONS=200
    - POSTGRES_SHARED_BUFFERS=256MB
    - POSTGRES_EFFECTIVE_CACHE_SIZE=1GB
```

Or create `overrides/postgres/postgresql.conf`:

```ini
max_connections = 200
shared_buffers = 256MB
effective_cache_size = 1GB
maintenance_work_mem = 64MB
checkpoint_completion_target = 0.9
wal_buffers = 16MB
default_statistics_target = 100
random_page_cost = 1.1
effective_io_concurrency = 200
work_mem = 2621kB
min_wal_size = 1GB
max_wal_size = 4GB
```

### 4. Tune Postfix

Create `overrides/postfix/main.cf`:

```conf
# Increase concurrency
default_process_limit = 100
smtpd_client_connection_count_limit = 50

# Queue management
maximal_queue_lifetime = 3d
bounce_queue_lifetime = 3d

# Performance
smtpd_timeout = 300s
smtp_connect_timeout = 30s
```

### 5. Optimize Dovecot

Create `overrides/dovecot/dovecot.conf`:

```conf
# Increase connections
mail_max_userip_connections = 50

# Performance
mail_fsync = optimized
maildir_very_dirty_syncs = yes

# Memory
vsz_limit = 512M
```

---

## Horizontal Scaling

For 500+ users: distribute load across multiple servers.

### Architecture

```
                    ┌──────────────┐
                    │ Load Balancer│
                    └──────┬───────┘
                           │
        ┌──────────────────┼──────────────────┐
        │                  │                  │
    ┌───▼────┐        ┌───▼────┐        ┌───▼────┐
    │SMTP    │        │SMTP    │        │SMTP    │
    │Server 1│        │Server 2│        │Server 3│
    └───┬────┘        └───┬────┘        └───┬────┘
        │                  │                  │
        └──────────────────┼──────────────────┘
                           │
                    ┌──────▼───────┐
                    │ Shared       │
                    │ Storage (NFS)│
                    └──────────────┘
                           │
                    ┌──────▼───────┐
                    │  Database    │
                    │  (Primary +  │
                    │   Replicas)  │
                    └──────────────┘
```

### 1. Shared Storage Setup

**Option A: NFS Server**

On NFS server:
```bash
# Install NFS
sudo apt-get install nfs-kernel-server

# Create shared directory
sudo mkdir -p /export/mail

# Configure exports
echo "/export/mail *(rw,sync,no_subtree_check,no_root_squash)" | sudo tee -a /etc/exports

# Start NFS
sudo systemctl restart nfs-kernel-server
```

On mail servers:
```bash
# Install NFS client
sudo apt-get install nfs-common

# Mount NFS
sudo mkdir -p /mnt/mail-storage
sudo mount NFS_SERVER_IP:/export/mail /mnt/mail-storage

# Add to fstab
echo "NFS_SERVER_IP:/export/mail /mnt/mail-storage nfs defaults 0 0" | sudo tee -a /etc/fstab
```

Update `docker-compose.yml`:
```yaml
volumes:
  mail-mail:
    driver: local
    driver_opts:
      type: nfs
      o: addr=NFS_SERVER_IP,rw
      device: ":/export/mail"
```

**Option B: Ceph/GlusterFS**

For larger deployments, use distributed storage like Ceph or GlusterFS.

### 2. Database Replication

**PostgreSQL Primary-Replica Setup:**

Primary server `docker-compose.yml`:
```yaml
database:
  environment:
    - POSTGRES_REPLICATION_MODE=master
    - POSTGRES_REPLICATION_USER=replicator
    - POSTGRES_REPLICATION_PASSWORD=secure_password
```

Replica server `docker-compose.yml`:
```yaml
database-replica:
  image: postgres:14-alpine
  environment:
    - POSTGRES_REPLICATION_MODE=slave
    - POSTGRES_MASTER_SERVICE_HOST=PRIMARY_IP
    - POSTGRES_REPLICATION_USER=replicator
    - POSTGRES_REPLICATION_PASSWORD=secure_password
```

### 3. Load Balancer Setup

**Using HAProxy:**

```bash
# Install HAProxy
sudo apt-get install haproxy
```

`/etc/haproxy/haproxy.cfg`:
```conf
global
    log /dev/log local0
    chroot /var/lib/haproxy
    stats socket /run/haproxy/admin.sock mode 660 level admin
    stats timeout 30s
    user haproxy
    group haproxy
    daemon

defaults
    log     global
    mode    tcp
    option  tcplog
    timeout connect 10s
    timeout client  1m
    timeout server  1m

# SMTP
frontend smtp_front
    bind *:25
    default_backend smtp_back

backend smtp_back
    balance roundrobin
    server smtp1 10.0.1.10:25 check
    server smtp2 10.0.1.11:25 check
    server smtp3 10.0.1.12:25 check

# IMAP
frontend imap_front
    bind *:993
    default_backend imap_back

backend imap_back
    balance leastconn
    server imap1 10.0.1.10:993 check
    server imap2 10.0.1.11:993 check
    server imap3 10.0.1.12:993 check

# HTTPS
frontend https_front
    bind *:443
    default_backend https_back

backend https_back
    balance leastconn
    server web1 10.0.1.10:443 check ssl verify none
    server web2 10.0.1.11:443 check ssl verify none
    server web3 10.0.1.12:443 check ssl verify none

# Stats
listen stats
    bind *:8404
    stats enable
    stats uri /stats
    stats refresh 30s
```

### 4. Docker Swarm Deployment

For automatic orchestration:

```bash
# Initialize swarm on first node
docker swarm init --advertise-addr YOUR_IP

# Join other nodes
docker swarm join --token TOKEN MANAGER_IP:2377
```

Update `docker-compose.yml` for swarm:
```yaml
version: '3.8'

services:
  smtp:
    deploy:
      replicas: 3
      update_config:
        parallelism: 1
        delay: 10s
      restart_policy:
        condition: on-failure
```

Deploy:
```bash
docker stack deploy -c docker-compose.yml mail-stack
```

---

## Storage Scaling

### 1. Monitor Disk Usage

```bash
# Check usage
df -h

# Find large directories
du -sh /var/lib/docker/volumes/* | sort -h

# Check per-user usage
docker exec mail-imap doveadm quota get -A
```

### 2. Expand Storage

**AWS EBS:**
```bash
# Resize volume
aws ec2 modify-volume --volume-id vol-xxxxx --size 200

# Resize filesystem
sudo resize2fs /dev/xvdf
```

**LVM:**
```bash
# Extend logical volume
sudo lvextend -L +50G /dev/mapper/vg-mail

# Resize filesystem
sudo resize2fs /dev/mapper/vg-mail
```

### 3. Archive Old Emails

Create `scripts/archive-old-emails.sh`:
```bash
#!/bin/bash
# Archive emails older than 1 year

ARCHIVE_DIR="/backups/archive"
CUTOFF_DATE=$(date -d "1 year ago" +%Y-%m-%d)

docker exec mail-imap doveadm search -A \
  BEFORE ${CUTOFF_DATE} \
  | while read user mailbox uid; do
      docker exec mail-imap doveadm move \
        -u ${user} Archive/${CUTOFF_DATE} \
        mailbox ${mailbox} ${uid}
    done
```

### 4. Implement Email Retention Policy

```bash
# Delete emails older than 7 years (compliance)
docker exec mail-imap doveadm expunge -A \
  BEFORE $(date -d "7 years ago" +%d-%b-%Y)
```

---

## Load Balancing Strategies

### 1. Round Robin

Distribute connections evenly across servers.

**Best for:** Equal server capacity

### 2. Least Connections

Route to server with fewest active connections.

**Best for:** Varying request complexity

### 3. IP Hash

Route based on client IP (session persistence).

**Best for:** Maintaining user sessions

### 4. Geographic Distribution

Route based on user location.

**Best for:** Global organizations

---

## High Availability

### 1. Redundancy Checklist

- [ ] Multiple SMTP servers
- [ ] Multiple IMAP servers
- [ ] Database replication (Primary + Replica)
- [ ] Shared storage (NFS/Ceph)
- [ ] Load balancer redundancy (VRRP/Keepalived)
- [ ] Multiple DNS servers
- [ ] Backup power supply
- [ ] Automated failover

### 2. Keepalived Setup (Load Balancer HA)

Install on both load balancers:
```bash
sudo apt-get install keepalived
```

`/etc/keepalived/keepalived.conf` (Primary):
```conf
vrrp_instance VI_1 {
    state MASTER
    interface eth0
    virtual_router_id 51
    priority 101
    advert_int 1

    authentication {
        auth_type PASS
        auth_pass secret123
    }

    virtual_ipaddress {
        10.0.1.100
    }
}
```

### 3. Automated Health Checks

```bash
#!/bin/bash
# health-monitor.sh

while true; do
  if ! curl -f http://localhost/health > /dev/null 2>&1; then
    echo "Health check failed, restarting services"
    docker-compose restart

    # Send alert
    curl -X POST https://alerts.example.com/webhook \
      -d '{"message":"Email server health check failed"}'
  fi

  sleep 60
done
```

### 4. Monitoring with Prometheus

Add to `docker-compose.yml`:
```yaml
prometheus:
  image: prom/prometheus
  volumes:
    - ./prometheus.yml:/etc/prometheus/prometheus.yml
  ports:
    - "9090:9090"

grafana:
  image: grafana/grafana
  ports:
    - "3001:3000"
  environment:
    - GF_SECURITY_ADMIN_PASSWORD=admin
```

---

## Performance Benchmarks

### Test Email Throughput

```bash
# Send test emails
for i in {1..1000}; do
  echo "Test email $i" | mail -s "Test $i" test@example.com
done

# Monitor queue
watch -n 1 'docker exec mail-smtp postqueue -p | tail -n 1'
```

### Measure Response Times

```bash
# IMAP response time
time openssl s_client -connect mail.tudiendongnghia.com:993

# API response time
curl -w "@curl-format.txt" -o /dev/null -s https://mail.tudiendongnghia.com/api/v1/health
```

---

## Cost Optimization

### Cloud Provider Pricing (Monthly Estimates)

| Provider | 4GB RAM / 2 CPU | 8GB RAM / 4 CPU | 16GB RAM / 8 CPU |
|----------|----------------|----------------|------------------|
| DigitalOcean | $24 | $48 | $96 |
| AWS | $30 | $60 | $120 |
| Hetzner | $12 | $24 | $48 |
| Linode | $24 | $48 | $96 |

### Savings Tips

1. **Use reserved instances** (save 30-50%)
2. **Auto-scaling** during off-hours
3. **Spot instances** for non-critical tasks
4. **Object storage** (S3) for attachments
5. **CDN** for static assets

---

## Migration Checklist

When scaling to new infrastructure:

- [ ] Backup all data
- [ ] Test new setup in parallel
- [ ] Update DNS records (lower TTL first)
- [ ] Migrate users in batches
- [ ] Monitor for 24-48 hours
- [ ] Decommission old servers
- [ ] Update documentation

---

## Next Steps

1. **Monitor current usage:** `./scripts/health-check.sh`
2. **Plan capacity:** Based on growth projections
3. **Test scaling:** In staging environment first
4. **Implement gradually:** One component at a time
5. **Document changes:** Update runbooks

---

## Need Help?

- Check monitoring dashboards
- Review logs: `docker-compose logs`
- Contact your hosting provider
- Consult Mailu documentation
