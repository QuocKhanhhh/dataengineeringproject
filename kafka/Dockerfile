FROM confluentinc/cp-kafka:7.6.0

ENV KAFKA_CONFLUENT_SUPPORT_METRICS_ENABLE="false"
ENV KAFKA_OFFSETS_TOPIC_REPLICATION_FACTOR="1"
ENV KAFKA_HEAP_OPTS="-Xmx512m -Xms512m"
ENV KAFKA_AUTO_CREATE_TOPICS_ENABLE="false"

USER root

COPY create_default_topic.sh /usr/local/bin/create_default_topic.sh

RUN chmod +x /usr/local/bin/create_default_topic.sh

USER appuser

CMD ["bash", "/usr/local/bin/create_default_topic.sh"]