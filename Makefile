# Load environment variables from .env file
ifneq (,$(wildcard ./.env))
    include .env
    export
endif

# Variables (with defaults if not set in .env)
DB_URL ?= postgresql://goose_demo:123456@localhost:5433/goose_demo
MIGRATIONS_DIR ?= pkg/db/migrations

# Colors for output
GREEN := \033[0;32m
YELLOW := \033[0;33m
RED := \033[0;31m
NC := \033[0m # No Color

.PHONY: help migrate-up migrate-down migrate-status migrate-create migrate-reset docker-up docker-down

# Default target
help: ## Show this help message
	@echo "$(GREEN)Available commands:$(NC)"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "  $(YELLOW)%-20s$(NC) %s\n", $$1, $$2}'

# Database migration commands
migrate-up: ## Run all pending migrations
	@echo "$(GREEN)Running migrations...$(NC)"
	goose -dir $(MIGRATIONS_DIR) postgres $(DB_URL) up

migrate-down: ## Rollback the last migration
	@echo "$(YELLOW)Rolling back last migration...$(NC)"
	goose -dir $(MIGRATIONS_DIR) postgres $(DB_URL) down

migrate-status: ## Show migration status
	@echo "$(GREEN)Migration status:$(NC)"
	goose -dir $(MIGRATIONS_DIR) postgres $(DB_URL) status

migrate-create: ## Create a new migration file (usage: make migrate-create NAME=migration_name)
	@if [ -z "$(NAME)" ]; then \
		echo "$(RED)Error: Please provide a migration name. Usage: make migrate-create NAME=migration_name$(NC)"; \
		exit 1; \
	fi
	@echo "$(GREEN)Creating migration: $(NAME)$(NC)"
	goose -dir $(MIGRATIONS_DIR) create $(NAME) sql

migrate-reset: ## Reset database (rollback all migrations)
	@echo "$(RED)Resetting database (rolling back all migrations)...$(NC)"
	goose -dir $(MIGRATIONS_DIR) postgres $(DB_URL) reset

migrate-version: ## Show current migration version
	@echo "$(GREEN)Current migration version:$(NC)"
	goose -dir $(MIGRATIONS_DIR) postgres $(DB_URL) version

# Docker commands
docker-up: ## Start PostgreSQL container only
	@echo "$(GREEN)Starting PostgreSQL container...$(NC)"
	docker-compose up -d db

docker-down: ## Stop all containers
	@echo "$(YELLOW)Stopping all containers...$(NC)"
	docker-compose down

docker-logs: ## Show PostgreSQL container logs
	@echo "$(GREEN)PostgreSQL container logs:$(NC)"
	docker-compose logs -f db

docker-app-logs: ## Show application container logs
	@echo "$(GREEN)Application container logs:$(NC)"
	docker-compose logs -f app

docker-build: ## Build application Docker image
	@echo "$(GREEN)Building application Docker image...$(NC)"
	docker-compose build app

docker-up-all: ## Start all services (database + application with auto-migrations)
	@echo "$(GREEN)Starting all services with auto-migrations...$(NC)"
	docker-compose up -d

docker-logs-all: ## Show logs from all containers
	@echo "$(GREEN)All container logs:$(NC)"
	docker-compose logs -f

# Combined commands
setup: docker-up ## Setup project (start database and run migrations)
	@echo "$(GREEN)Waiting for database to be ready...$(NC)"
	@sleep 5
	@make migrate-up

teardown: migrate-reset docker-down ## Teardown project (reset database and stop container)

# Development commands
dev-reset: ## Reset development environment
	@echo "$(YELLOW)Resetting development environment...$(NC)"
	@make migrate-reset
	@make migrate-up

# Build and run
build: ## Build the Go application
	@echo "$(GREEN)Building application...$(NC)"
	go build -o bin/goose_demo .

run: build ## Build and run the application
	@echo "$(GREEN)Running application...$(NC)"
	./bin/goose_demo

clean: ## Clean build artifacts
	@echo "$(YELLOW)Cleaning build artifacts...$(NC)"
	rm -rf bin/

# Test database connection
test-db: ## Test database connection
	@echo "$(GREEN)Testing database connection...$(NC)"
	goose -dir $(MIGRATIONS_DIR) postgres $(DB_URL) version || echo "$(RED)Database connection failed$(NC)"
