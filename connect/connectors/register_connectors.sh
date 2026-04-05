#!/bin/sh

/etc/confluent/docker/run &

echo "Waiting for Kafka Connect to be ready..."
until [ "$(curl -sf -o /dev/null -w '%{http_code}' http://localhost:8083/connectors)" = "200" ]; do
    echo "$(date) Kafka Connect not ready yet, waiting..."
    sleep 5
done
echo "$(date) Kafka Connect is ready"

for connector in *.json; do
    echo "Registering connector: $connector"
    result=$(curl -sf -X POST http://localhost:8083/connectors \
        -H "Content-Type: application/json" \
        -d @"$connector")
    if [ $? -eq 0 ]; then
        echo "Successfully registered: $connector"
    else
        echo "Failed to register: $connector"
        echo "Response: $result"
    fi
done

sleep infinity