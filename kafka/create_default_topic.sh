#!/bin/sh

/etc/confluent/docker/run &

echo "Waiting for Kafka broker to be ready..."
START_TIMEOUT=600
count=0
step=10

until kafka-topics --bootstrap-server localhost:9092 --list > /dev/null 2>&1; do
    echo "Kafka not ready yet, waiting..."
    sleep $step
    count=$((count + step))
    if [ $count -ge $START_TIMEOUT ]; then
        echo "Timed out waiting for Kafka after ${START_TIMEOUT}s"
        exit 1
    fi
done

echo "Kafka is ready. Creating topic: $DEFAULT_TOPIC"
kafka-topics --create \
    --if-not-exists \
    --bootstrap-server localhost:9092 \
    --partitions 1 \
    --replication-factor 1 \
    --topic "$DEFAULT_TOPIC"

echo "Topic $DEFAULT_TOPIC created"
sleep infinity