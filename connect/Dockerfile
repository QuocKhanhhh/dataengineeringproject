FROM confluentinc/cp-kafka-connect:7.6.0

USER root

RUN confluent-hub install --no-prompt mongodb/kafka-connect-mongodb:latest && \
    confluent-hub install --no-prompt confluentinc/kafka-connect-elasticsearch:latest && \
    confluent-hub install --no-prompt debezium/debezium-connector-mongodb:latest && \
    confluent-hub install --no-prompt confluentinc/kafka-connect-s3:latest

ENV CONNECT_KAFKA_HEAP_OPTS="-Xms512m -Xmx512m"
ENV CONNECT_CONFIG_STORAGE_TOPIC="connect-configs"
ENV CONNECT_CONFIG_STORAGE_REPLICATION_FACTOR="1"
ENV CONNECT_OFFSET_STORAGE_TOPIC="connect-offsets"
ENV CONNECT_OFFSET_STORAGE_REPLICATION_FACTOR="1"
ENV CONNECT_STATUS_STORAGE_TOPIC="connect-status"
ENV CONNECT_STATUS_STORAGE_REPLICATION_FACTOR="1"
ENV CONNECT_GROUP_ID="100"
ENV CONNECT_KEY_CONVERTER="org.apache.kafka.connect.json.JsonConverter"
ENV CONNECT_VALUE_CONVERTER="org.apache.kafka.connect.json.JsonConverter"
ENV CONNECT_PLUGIN_PATH="/usr/share/java,/usr/share/confluent-hub-components"

COPY connectors /etc/kafka-connect/connectors

WORKDIR /etc/kafka-connect/connectors

RUN chmod +x ./register_connectors.sh

CMD ["bash", "/etc/kafka-connect/connectors/register_connectors.sh"]