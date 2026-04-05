FROM minio/minio:RELEASE.2024-06-04T19-20-08Z

COPY --from=minio/mc:RELEASE.2024-05-24T09-08-49Z /usr/bin/mc /usr/local/bin/mc

COPY create_default_bucket.sh /usr/local/bin/create_default_bucket.sh

RUN chmod +x /usr/local/bin/create_default_bucket.sh

ENTRYPOINT ["sh", "/usr/local/bin/create_default_bucket.sh"]