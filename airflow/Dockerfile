FROM apache/airflow:2.9.2-python3.11

USER root

RUN apt-get update && apt-get install -y --no-install-recommends \
        gcc \
        python3-dev \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

USER airflow

WORKDIR /opt/airflow

COPY requirements.txt .
COPY entrypoint.sh .

RUN pip install --no-cache-dir --upgrade pip \
    && pip install --no-cache-dir -r requirements.txt

ENV PYTHONPATH="${PYTHONPATH}:/opt/airflow/modules"
ENV AIRFLOW__CORE__EXECUTOR="LocalExecutor"
ENV AIRFLOW__SCHEDULER__MIN_FILE_PROCESS_INTERVAL="15"
ENV AIRFLOW__WEBSERVER__WORKER_REFRESH_INTERVAL="450"
ENV AIRFLOW__WEBSERVER__WEB_SERVER_WORKER_TIMEOUT="150"

ENTRYPOINT ["/bin/bash", "/opt/airflow/entrypoint.sh"]