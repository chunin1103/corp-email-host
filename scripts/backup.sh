#!/bin/sh
# Backup script for email server
# Runs automatically via Docker or can be run manually

BACKUP_DIR="/backups"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_NAME="email-backup-${TIMESTAMP}"
RETENTION_DAYS=${BACKUP_RETENTION_DAYS:-30}

echo "Starting backup: ${BACKUP_NAME}"

# Create backup directory
mkdir -p "${BACKUP_DIR}/${BACKUP_NAME}"

# Backup email data
echo "Backing up email data..."
tar -czf "${BACKUP_DIR}/${BACKUP_NAME}/mail-data.tar.gz" -C /data . 2>/dev/null || true
tar -czf "${BACKUP_DIR}/${BACKUP_NAME}/mail-mail.tar.gz" -C /mail . 2>/dev/null || true

# Backup database
echo "Backing up database..."
if [ -d "/postgres" ]; then
    tar -czf "${BACKUP_DIR}/${BACKUP_NAME}/postgres.tar.gz" -C /postgres . 2>/dev/null || true
fi

# Create backup info file
cat > "${BACKUP_DIR}/${BACKUP_NAME}/info.txt" <<EOF
Backup Created: $(date)
Hostname: $(hostname)
EOF

# Calculate backup size
BACKUP_SIZE=$(du -sh "${BACKUP_DIR}/${BACKUP_NAME}" | cut -f1)
echo "Backup completed: ${BACKUP_SIZE}"

# Clean up old backups
echo "Cleaning up backups older than ${RETENTION_DAYS} days..."
find "${BACKUP_DIR}" -maxdepth 1 -type d -name "email-backup-*" -mtime +${RETENTION_DAYS} -exec rm -rf {} \;

echo "Backup finished: ${BACKUP_NAME}"
