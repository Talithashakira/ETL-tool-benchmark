#!/bin/bash

# ============================================
# Script: Generate TPC-C Data using BenchBase
# ============================================

set -e  # Exit on error

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function: Print colored message
print_message() {
    local color=$1
    shift
    echo -e "${color}$@${NC}"
}

# Function: Check if database is ready
check_database() {
    local max_attempts=30
    local attempt=1
    
    print_message $BLUE "⏳ Checking database connection..."
    
    while [ $attempt -le $max_attempts ]; do
        if docker exec postgres-source pg_isready -U etl_user -d tpcc_source > /dev/null 2>&1; then
            print_message $GREEN "✅ Database is ready!"
            return 0
        fi
        
        print_message $YELLOW "⏳ Waiting for database... (attempt $attempt/$max_attempts)"
        sleep 2
        ((attempt++))
    done
    
    print_message $RED "❌ Database not ready after $max_attempts attempts"
    return 1
}

# Function: Clear existing TPC-C data
clear_tpcc_data() {
    print_message $BLUE "🧹 Clearing existing TPC-C data..."
    
    docker exec postgres-source psql -U etl_user -d tpcc_source -c "
        DROP SCHEMA IF EXISTS public CASCADE;
        CREATE SCHEMA public;
        GRANT ALL ON SCHEMA public TO etl_user;
    " > /dev/null 2>&1
    
    print_message $GREEN "✅ Existing data cleared"
}

# Function: Generate TPC-C data
generate_tpcc_data() {
    local scale=$1
    local config_file="tpcc_${scale}.xml"
    
    print_message $BLUE "📊 Generating TPC-C ${scale} dataset..."
    print_message $YELLOW "Config: $config_file"
    
    # Run BenchBase in container
    docker run --rm \
        --network etl-benchmark-net \
        -v "$(pwd)/configs/benchbase:/benchbase/config:ro" \
        -v "$(pwd)/data/benchbase-output:/benchbase/results" \
        benchbase/benchbase:latest \
        java -jar benchbase.jar \
            -b tpcc \
            -c "/benchbase/config/${config_file}" \
            --create=true \
            --load=true \
            --execute=false
    
    if [ $? -eq 0 ]; then
        print_message $GREEN "✅ TPC-C ${scale} dataset generated successfully!"
    else
        print_message $RED "❌ Failed to generate TPC-C ${scale} dataset"
        return 1
    fi
}

# Function: Get dataset statistics
get_dataset_stats() {
    print_message $BLUE "📈 Collecting dataset statistics..."
    
    docker exec postgres-source psql -U etl_user -d tpcc_source -c "
        SELECT 
            schemaname,
            tablename,
            pg_size_pretty(pg_total_relation_size(schemaname||'.'||tablename)) AS size,
            n_tup_ins AS rows
        FROM pg_stat_user_tables
        ORDER BY pg_total_relation_size(schemaname||'.'||tablename) DESC;
    "
    
    print_message $BLUE "📊 Total database size:"
    docker exec postgres-source psql -U etl_user -d tpcc_source -c "
        SELECT pg_size_pretty(pg_database_size('tpcc_source')) AS database_size;
    "
}

# Function: Backup dataset
backup_dataset() {
    local scale=$1
    local backup_dir="data/datasets/${scale}"
    
    print_message $BLUE "💾 Creating backup for ${scale} dataset..."
    
    mkdir -p "$backup_dir"
    
    docker exec postgres-source pg_dump \
        -U etl_user \
        -d tpcc_source \
        -F c \
        -f "/backup/${scale}_backup.dump"
    
    mv "data/postgres-source/${scale}_backup.dump" "$backup_dir/"
    
    print_message $GREEN "✅ Backup created: ${backup_dir}/${scale}_backup.dump"
}

# ============================================
# Main Script
# ============================================

# Check arguments
if [ $# -ne 1 ]; then
    print_message $RED "Usage: $0 {small|medium|large}"
    exit 1
fi

SCALE=$1

# Validate scale
case $SCALE in
    small|medium|large)
        ;;
    *)
        print_message $RED "❌ Invalid scale: $SCALE"
        print_message $YELLOW "Valid options: small, medium, large"
        exit 1
        ;;
esac

# Main execution
print_message $BLUE "════════════════════════════════════════════════"
print_message $BLUE "  TPC-C Data Generation - ${SCALE^^} Dataset"
print_message $BLUE "════════════════════════════════════════════════"

# Step 1: Check database
check_database || exit 1

# Step 2: Clear existing data
clear_tpcc_data

# Step 3: Generate data
generate_tpcc_data $SCALE || exit 1

# Step 4: Get statistics
get_dataset_stats

# Step 5: Backup dataset
backup_dataset $SCALE

print_message $GREEN "════════════════════════════════════════════════"
print_message $GREEN "  ✅ ${SCALE^^} Dataset Generation Complete!"
print_message $GREEN "════════════════════════════════════════════════"
