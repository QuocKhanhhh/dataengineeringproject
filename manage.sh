#!/bin/sh

export MSYS_NO_PATHCONV=1

argument=$1

if [ -z "$argument" ]; then
    echo "Usage: ./manage.sh [up|stop|down|down-all]"
    exit 1
fi

if [ -f ".env" ]; then
    export $(grep -v '^#' .env | sed 's/\r$//' | xargs)
fi

if [ "$argument" = "up" ]; then

    if [ ! -f ".env" ]; then
        if [ -f ".env.example" ]; then
            echo ".env not found, copying from .env.example..."
            cp .env.example .env
            echo "Please fill in the required values in .env"
            exit 1
        else
            echo "Error: .env file not found"
            exit 1
        fi
    fi

    echo "Starting MongoDB with 4-Phase Init Script..."
    # Thêm --build để đảm bảo các thay đổi trong Dockerfile/script init luôn được áp dụng
    docker compose up -d --build mongo

    # Đợi MongoDB hoàn thành Phase 4 (Khởi động lại với KeyFile)
    echo "Waiting for MongoDB to be ready (Production Mode)..."
    until docker exec mongo mongosh \
        -u "${MONGO_ADMIN}" \
        -p "${MONGO_ADMIN_PASSWORD}" \
        --authenticationDatabase admin \
        --eval "db.runCommand({ ping: 1 })" \
        --quiet > /dev/null 2>&1; do
        echo "MongoDB is initializing (State: $(docker exec mongo mongosh --eval "db.isMaster().ismaster" --quiet 2>/dev/null || echo "Starting")), please wait..."
        sleep 5
    done
    
    echo "✅ MongoDB is up and running in PRIMARY mode with Auth enabled!"

    echo "Starting remaining services..."
    docker compose up -d 

elif [ "$argument" = "stop" ]; then
    docker compose stop

elif [ "$argument" = "down" ]; then
    docker compose down

elif [ "$argument" = "down-all" ]; then
    echo "DANGER: Removing all containers and VOLUMES..."
    docker compose down -v

else
    echo "Unknown argument: $argument. Options: up, stop, down, down-all"
    exit 1
fi