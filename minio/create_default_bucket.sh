#!/bin/sh

echo "Starting MinIO server..."
minio server /data --console-address ":9001" &

echo "Waiting for MinIO to be ready..."
until curl -sf http://localhost:9000/minio/health/live; do
    echo "MinIO not ready yet, retrying..."
    sleep 2
done
echo "MinIO is ready"

echo "Configuring mc alias..."
mc alias set local http://localhost:9000 \
    "$MINIO_ROOT_USER" "$MINIO_ROOT_PASSWORD"

echo "Creating default bucket: $DEFAULT_BUCKET"
mc mb --ignore-existing "local/$DEFAULT_BUCKET"
echo "Bucket $DEFAULT_BUCKET created"

sleep infinity