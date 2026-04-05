#!/bin/sh

echo "Waiting for Elasticsearch to be ready..."
until [ "$(curl -sf -o /dev/null -w '%{http_code}' http://$ELASTIC_HOST:9200)" = "200" ]; do
    echo "$(date) Elasticsearch not ready, waiting..."
    sleep 5
done
echo "$(date) Elasticsearch is ready"

echo "Running migrations..."
python manage.py makemigrations --noinput
python manage.py migrate --run-syncdb --noinput

echo "Creating Elasticsearch index..."
python manage.py search_index --create

echo "Collecting static files..."
python manage.py collectstatic --noinput

echo "Starting uWSGI..."
uwsgi --socket :8000 --master --enable-threads --module core.wsgi