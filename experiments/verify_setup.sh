#!/bin/bash

# ============================================
# Script: Verify Infrastructure Setup
# ============================================

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

print_check() {
    if [ $1 -eq 0 ]; then
        echo -e "${GREEN}✅ $2${NC}"
        return 0
    else
        echo -e "${RED}❌ $2${NC}"
        return 1
    fi
}

echo "═══════════════════════════════════════════════"
echo "  Infrastructure Verification"
echo "═══════════════════════════════════════════════"
echo ""

# Check Docker
docker --version > /dev/null 2>&1
print_check $? "Docker installed"

# Check Docker Compose
docker compose version > /dev/null 2>&1
print_check $? "Docker Compose installed"

# Check network
docker network inspect etl-benchmark-net > /dev/null 2>&1
print_check $? "Docker network exists"

# Check source database
docker exec postgres-source pg_isready -U etl_user > /dev/null 2>&1
print_check $? "Source database is healthy"

# Check target database
docker exec postgres-target pg_isready -U etl_user > /dev/null 2>&1
print_check $? "Target database is healthy"

# Check source database tables
SOURCE_TABLES=$(docker exec postgres-source psql -U etl_user -d tpcc_source -t -c "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='public';" 2>/dev/null | tr -d ' ')
if [ "$SOURCE_TABLES" -gt 0 ]; then
    print_check 0 "Source database has tables ($SOURCE_TABLES tables)"
else
    print_check 1 "Source database is empty - run: make data-small"
fi

# Check target database schema
docker exec postgres-target psql -U etl_user -d tpcc_target -t -c "\dn dw" > /dev/null 2>&1
print_check $? "Target database schema 'dw' exists"

echo ""
echo "═══════════════════════════════════════════════"
