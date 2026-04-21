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
        # ... (giữ nguyên phần kiểm tra .env của bạn)
        cp .env.example .env
    fi

    echo "Starting MongoDB..."
    docker compose up -d --build mongo

    echo "Waiting for MongoDB to be ready..."
    until docker exec mongo mongosh \
        -u "${MONGO_ADMIN}" -p "${MONGO_ADMIN_PASSWORD}" \
        --authenticationDatabase admin \
        --eval "db.runCommand({ ping: 1 })" \
        --quiet > /dev/null 2>&1; do
        sleep 5
    done
    
    # ĐIỂM SỬA 1: Ép MongoDB nhận diện host là 'mongo' thay vì 'localhost'
    # Điều này giúp Kafka Connect kết nối được vào Replica Set
    echo "Configuring Replica Set member identity..."
    docker exec mongo mongosh -u "${MONGO_ADMIN}" -p "${MONGO_ADMIN_PASSWORD}" --authenticationDatabase admin --eval "
        cfg = rs.conf();
        cfg.members[0].host = 'mongo:27017';
        rs.reconfig(cfg, {force: true});
    "

    echo "✅ MongoDB is ready at mongo:27017"

    echo "Starting remaining services..."
    docker compose up -d 

    echo "Waiting for Kafka Connect to be ready..."
    until curl -s http://localhost:8083/connectors > /dev/null; do
        echo "Kafka Connect is initializing..."
        sleep 5
    done

    echo "✅ Kafka Connect is ready!"

    # ĐIỂM SỬA 2: Nạp Connector bằng lệnh PUT (Upsert) để tránh lỗi "already exists"
    for connector_file in connect/connectors/*.json; do
        connector_name=$(basename "$connector_file" .json)
        echo "Configuring connector: $connector_name"
        # Trích xuất phần 'config' từ file JSON để gửi qua lệnh PUT
        config_content=$(jq .config "$connector_file")
        curl -s -X PUT -H "Content-Type: application/json" \
             -d "$config_content" \
             "http://localhost:8083/connectors/$connector_name/config"
    done

    # ĐIỂM SỬA 3: Mồi dữ liệu vào đúng database 'news' (Khớp với Debezium config)
    echo "Seeding initial data..."
    docker exec mongo mongosh \
        -u "${MONGO_ADMIN}" -p "${MONGO_ADMIN_PASSWORD}" \
        --authenticationDatabase admin \
        --eval "db.getSiblingDB('news').rss_news.insertOne({init: true, timestamp: new Date()})"

    echo "🚀 System is fully automated and running!"

# ... (các phần stop|down|down-all giữ nguyên)
elif [ "$argument" = "down-all" ]; then
    echo "DANGER: Removing all containers and VOLUMES..."
    docker compose down -v
# ...
fi