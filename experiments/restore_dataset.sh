#!/bin/bash

# ============================================
# Script: Restore TPC-C Dataset from Backup
# ============================================

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m'

print_message() {
    echo -e "${1}$2${NC}"
}

# Check arguments
if [ $# -ne 1 ]; then
    print_message $RED "Usage: $0 {small|medium|large}"
    exit 1
fi

SCALE=$1
BACKUP_FILE="data/datasets/${SCALE}/${SCALE}_backup.dump"

# Validate backup exists
if [ ! -f "$BACKUP_FILE" ]; then
    print_message $RED "❌ Backup not found: $BACKUP_FILE"
    print_message $BLUE "Run: make data-${SCALE} to generate dataset first"
    exit 1
fi

print_message $BLUE "📦 Restoring ${SCALE} dataset from backup..."

# Clear existing data
docker exec postgres-source psql -U etl_user -d tpcc_source -c "
    DROP SCHEMA IF EXISTS public CASCADE;
    CREATE SCHEMA public;
    GRANT ALL ON SCHEMA public TO etl_user;
" > /dev/null 2>&1

# Copy backup to container
docker cp "$BACKUP_FILE" postgres-source:/tmp/restore.dump

# Restore backup
docker exec postgres-source pg_restore \
    -U etl_user \
    -d tpcc_source \
    -F c \
    /tmp/restore.dump

# Cleanup
docker exec postgres-source rm /tmp/restore.dump

print_message $GREEN "✅ ${SCALE} dataset restored successfully!"
