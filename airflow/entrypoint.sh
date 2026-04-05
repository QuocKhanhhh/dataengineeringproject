#!/bin/bash

echo "Initializing Airflow database..."
airflow db upgrade

echo "Creating admin user..."
airflow users create \
    --username admin \
    --password admin \
    --firstname Admin \
    --lastname Admin \
    --role Admin \
    --email admin@example.com 2>/dev/null || true

airflow scheduler &
    
echo "Starting Airflow webserver..."

exec airflow webserver