#!/bin/sh

# 1. Khởi động Kafka Connect ở background
/etc/confluent/docker/run &

echo "Waiting for Kafka Connect to be ready..."
# Đợi đến khi API trả về code 200
until [ "$(curl -sf -o /dev/null -w '%{http_code}' http://localhost:8083/connectors)" = "200" ]; do
    echo "$(date) Kafka Connect not ready yet, waiting..."
    sleep 5
done

echo "$(date) Kafka Connect is ready. Waiting 15s for plugins to be fully loaded..."
sleep 15

# 2. Đăng ký các connector từ file JSON
for connector in *.json; do
    echo "Registering connector: $connector"
    result=$(curl -sf -X POST http://localhost:8083/connectors \
        -H "Content-Type: application/json" \
        -d @"$connector")
    
    if [ $? -eq 0 ]; then
        echo "Successfully registered: $connector"
    else
        echo "Failed to register: $connector"
    fi
done

# QUAN TRỌNG: Giữ script chạy để container không bị exit
echo "All connectors registered. System is running..."
wait