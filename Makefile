.PHONY: help setup network infra-up infra-down mage-up mage-down airflow-up airflow-down monitoring-up clean reset

# ============================================
# Help Target
# ============================================
help:
	@echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
	@echo "  ETL Performance Benchmark - Command Reference"
	@echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
	@echo ""
	@echo "📋 Setup Commands:"
	@echo "  make setup           Setup project environment"
	@echo "  make network         Create Docker network"
	@echo ""
	@echo "🚀 Infrastructure Commands:"
	@echo "  make infra-up        Start PostgreSQL databases"
	@echo "  make infra-down      Stop PostgreSQL databases"
	@echo "  make infra-logs      Show infrastructure logs"
	@echo ""
	@echo "📊 Data Generation:"
	@echo "  make data-small      Generate small dataset (~100 MB)"
	@echo "  make data-medium     Generate medium dataset (~1 GB)"
	@echo "  make data-large      Generate large dataset (~5 GB)"
	@echo "  make data-all        Generate all datasets"
	@echo ""
	@echo "🔮 Mage.ai Commands:"
	@echo "  make mage-up         Start Mage.ai container"
	@echo "  make mage-down       Stop Mage.ai container"
	@echo "  make mage-logs       Show Mage.ai logs"
	@echo "  make mage-shell      Access Mage.ai shell"
	@echo ""
	@echo "✈️  Airflow Commands:"
	@echo "  make airflow-up      Start Airflow containers"
	@echo "  make airflow-down    Stop Airflow containers"
	@echo "  make airflow-logs    Show Airflow logs"
	@echo "  make airflow-shell   Access Airflow scheduler shell"
	@echo ""
	@echo "📈 Monitoring:"
	@echo "  make monitoring-up   Start monitoring tools (cAdvisor)"
	@echo "  make monitoring-down Stop monitoring tools"
	@echo ""
	@echo "🧪 Experiment Commands:"
	@echo "  make experiment      Run full experiment cycle"
	@echo "  make test-mage       Test Mage.ai pipeline"
	@echo "  make test-airflow    Test Airflow DAG"
	@echo ""
	@echo "🧹 Cleanup Commands:"
	@echo "  make clean           Stop all containers"
	@echo "  make clean-data      Remove all generated data"
	@echo "  make reset           Full reset (⚠️  Destructive)"
	@echo ""
	@echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# ============================================
# Setup Commands
# ============================================
setup: network
	@echo "🔧 Setting up project environment..."
	@chmod +x experiments/*.sh
	@mkdir -p data/{postgres-source,postgres-target,benchbase-output,datasets/{small,medium,large}}
	@mkdir -p results/{mage,airflow}/{small,medium,large}
	@echo "✅ Setup complete!"

network:
	@echo "🌐 Creating Docker network..."
	@docker network create etl-benchmark-net 2>/dev/null || echo "✅ Network already exists"

# ============================================
# Infrastructure Commands
# ============================================
infra-up: network
	@echo "🚀 Starting PostgreSQL infrastructure..."
	@docker compose up -d postgres-source postgres-target
	@echo "⏳ Waiting for databases to be healthy..."
	@sleep 15
	@echo "✅ Infrastructure is ready!"
	@echo ""
	@echo "📊 Database URLs:"
	@echo "  Source: postgresql://etl_user:***@localhost:5432/tpcc_source"
	@echo "  Target: postgresql://etl_user:***@localhost:5433/tpcc_target"

infra-down:
	@echo "🛑 Stopping PostgreSQL infrastructure..."
	@docker compose stop postgres-source postgres-target
	@echo "✅ Infrastructure stopped"

infra-logs:
	@docker compose logs -f postgres-source postgres-target

# ============================================
# Data Generation Commands
# ============================================
data-small: infra-up
	@echo "📊 Generating SMALL dataset (~100 MB)..."
	@./experiments/generate_data.sh small

data-medium: infra-up
	@echo "📊 Generating MEDIUM dataset (~1 GB)..."
	@./experiments/generate_data.sh medium

data-large: infra-up
	@echo "📊 Generating LARGE dataset (~5 GB)..."
	@./experiments/generate_data.sh large

data-all: data-small data-medium data-large
	@echo "✅ All datasets generated!"

# ============================================
# Mage.ai Commands
# ============================================
mage-up: infra-up
	@echo "🔮 Starting Mage.ai..."
	@docker compose -f docker-compose.yml -f docker-compose.mage.yml --profile mage up -d
	@echo "⏳ Waiting for Mage.ai to be ready..."
	@sleep 20
	@echo "✅ Mage.ai is ready!"
	@echo "🌐 Web UI: http://localhost:6789"

mage-down:
	@echo "🛑 Stopping Mage.ai..."
	@docker compose -f docker-compose.yml -f docker-compose.mage.yml --profile mage down
	@echo "✅ Mage.ai stopped"

mage-logs:
	@docker compose -f docker-compose.yml -f docker-compose.mage.yml logs -f mage

mage-shell:
	@docker exec -it mage-etl /bin/bash

# ============================================
# Airflow Commands
# ============================================
airflow-up: infra-up
	@echo "✈️  Starting Airflow..."
	@docker compose -f docker-compose.yml -f docker-compose.airflow.yml --profile airflow up -d
	@echo "⏳ Waiting for Airflow to be ready..."
	@sleep 30
	@echo "✅ Airflow is ready!"
	@echo "🌐 Web UI: http://localhost:8080"
	@echo "👤 Username: admin"
	@echo "🔑 Password: admin"

airflow-down:
	@echo "🛑 Stopping Airflow..."
	@docker compose -f docker-compose.yml -f docker-compose.airflow.yml --profile airflow down
	@echo "✅ Airflow stopped"

airflow-logs:
	@docker compose -f docker-compose.yml -f docker-compose.airflow.yml logs -f airflow-scheduler airflow-webserver

airflow-shell:
	@docker exec -it airflow-scheduler /bin/bash

# ============================================
# Monitoring Commands
# ============================================
monitoring-up:
	@echo "📈 Starting monitoring tools..."
	@docker compose -f docker-compose.monitoring.yml --profile monitoring up -d
	@echo "✅ Monitoring tools started!"
	@echo "🌐 cAdvisor: http://localhost:8081"

monitoring-down:
	@docker compose -f docker-compose.monitoring.yml --profile monitoring down

# ============================================
# Cleanup Commands
# ============================================
clean:
	@echo "🧹 Stopping all containers..."
	@docker compose -f docker-compose.yml -f docker-compose.mage.yml -f docker-compose.airflow.yml -f docker-compose.monitoring.yml down
	@echo "✅ All containers stopped"

clean-data:
	@echo "⚠️  Removing all generated data..."
	@read -p "Are you sure? [y/N] " confirm && [ "$$confirm" = "y" ] || exit 1
	@rm -rf data/datasets/*
	@rm -rf data/benchbase-output/*
	@rm -rf results/*
	@echo "✅ Data cleaned"

reset: clean
	@echo "⚠️  FULL RESET - This will delete all data and volumes!"
	@read -p "Are you absolutely sure? [y/N] " confirm && [ "$$confirm" = "y" ] || exit 1
	@docker compose -f docker-compose.yml -f docker-compose.mage.yml -f docker-compose.airflow.yml down -v
	@docker volume prune -f
	@rm -rf data/*
	@rm -rf results/*
	@echo "✅ Full reset complete"
