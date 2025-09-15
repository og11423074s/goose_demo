#!/bin/sh

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo "${GREEN}Starting Goose Demo Application...${NC}"

# Set default values if environment variables are not set
DB_URL=${DB_URL:-"postgresql://goose_demo:123456@localhost:5433/goose_demo"}
MIGRATIONS_DIR=${MIGRATIONS_DIR:-"pkg/db/migrations"}

echo "${YELLOW}Database URL: ${DB_URL}${NC}"
echo "${YELLOW}Migrations directory: ${MIGRATIONS_DIR}${NC}"

# Function to wait for database to be ready
wait_for_db() {
    echo "${YELLOW}Waiting for database to be ready...${NC}"
    
    # Extract database connection details for pg_isready
    DB_HOST=$(echo $DB_URL | sed -n 's/.*@\([^:]*\):.*/\1/p')
    DB_PORT=$(echo $DB_URL | sed -n 's/.*:\([0-9]*\)\/.*/\1/p')
    DB_NAME=$(echo $DB_URL | sed -n 's/.*\/\([^?]*\).*/\1/p')
    
    # Wait for PostgreSQL to be ready
    max_attempts=30
    attempt=1
    
    while [ $attempt -le $max_attempts ]; do
        if goose -dir $MIGRATIONS_DIR postgres $DB_URL version >/dev/null 2>&1; then
            echo "${GREEN}Database is ready!${NC}"
            return 0
        fi
        
        echo "${YELLOW}Attempt $attempt/$max_attempts: Database not ready yet, waiting...${NC}"
        sleep 2
        attempt=$((attempt + 1))
    done
    
    echo "${RED}Error: Database is not ready after $max_attempts attempts${NC}"
    return 1
}

# Function to run migrations
run_migrations() {
    echo "${GREEN}Running database migrations...${NC}"
    
    if goose -dir $MIGRATIONS_DIR postgres $DB_URL up; then
        echo "${GREEN}Migrations completed successfully!${NC}"
        return 0
    else
        echo "${RED}Error: Failed to run migrations${NC}"
        return 1
    fi
}

# Function to show migration status
show_migration_status() {
    echo "${GREEN}Current migration status:${NC}"
    goose -dir $MIGRATIONS_DIR postgres $DB_URL status
}

# Main execution
echo "${GREEN}=== Database Migration Process ===${NC}"

# Wait for database to be ready
if ! wait_for_db; then
    echo "${RED}Exiting due to database connection failure${NC}"
    exit 1
fi

# Run migrations
if ! run_migrations; then
    echo "${RED}Exiting due to migration failure${NC}"
    exit 1
fi

# Show final status
show_migration_status

echo "${GREEN}=== Starting Application ===${NC}"

# Start the main application
exec ./binary "$@"
