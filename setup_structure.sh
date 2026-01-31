#!/bin/bash

echo "Creating project structure..."

# Root directories
mkdir -p configs/{monitoring,benchbase}
mkdir -p data/{postgres-source,postgres-target,benchbase-output,datasets/{small,medium,large}}
mkdir -p mage/{pipelines,data_loaders,data_exporters,transformers}
mkdir -p airflow/{dags,logs,plugins,config}
mkdir -p postgres/init-scripts
mkdir -p monitoring/scripts
mkdir -p experiments
mkdir -p results/{mage/{small,medium,large},airflow/{small,medium,large}}

# Create placeholder files
touch .env
touch Makefile
touch docker-compose.yml
touch docker-compose.mage.yml
touch docker-compose.airflow.yml
touch docker-compose.monitoring.yml

# Create README
cat > README.md << 'READMEEOF'
# ETL Performance Benchmark: Mage.ai vs Apache Airflow

## Struktur Proyek
- `configs/`: Konfigurasi untuk monitoring dan BenchBase
- `data/`: Data persistence untuk PostgreSQL dan datasets
- `mage/`: Implementasi pipeline Mage.ai
- `airflow/`: Implementasi DAG Airflow
- `postgres/`: Init scripts dan config PostgreSQL
- `experiments/`: Scripts untuk menjalankan eksperimen
- `results/`: Output hasil eksperimen
READMEEOF

echo "✅ Project structure created successfully!"
tree -L 2 -d .

