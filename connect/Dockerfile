FROM confluentinc/cp-kafka-connect:7.6.0

USER root

# 1. Cài đặt các plugin (Giữ nguyên các plugin bạn cần)
RUN confluent-hub install --no-prompt mongodb/kafka-connect-mongodb:latest && \
    confluent-hub install --no-prompt confluentinc/kafka-connect-elasticsearch:latest && \
    confluent-hub install --no-prompt debezium/debezium-connector-mongodb:2.5.4 && \
    confluent-hub install --no-prompt confluentinc/kafka-connect-s3:latest

# 2. BƯỚC QUAN TRỌNG: Đưa các file JAR của Debezium ra ngoài vùng "vàng"
# Lệnh này quét mọi file .jar của Debezium và đưa vào /usr/share/java/debezium-mongodb
# Sửa đoạn nạp JAR thành thế này:
RUN mkdir -p /usr/share/confluent-hub-components/debezium-connector-mongodb/lib && \
    cp /usr/share/confluent-hub-components/debezium-debezium-connector-mongodb/lib/*.jar /usr/share/confluent-hub-components/debezium-connector-mongodb/lib/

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

# 3. Cập nhật lại PATH để quét cả thư mục mới tạo
ENV CONNECT_PLUGIN_PATH="/usr/share/java,/usr/share/confluent-hub-components"

COPY connectors /etc/kafka-connect/connectors
WORKDIR /etc/kafka-connect/connectors
RUN chmod +x ./register_connectors.sh

CMD ["./register_connectors.sh"]