# ./mongo/Dockerfile
FROM mongo:7

# Cài đặt OpenSSL để tạo keyfile (nếu image chưa có)
USER root

# Tạo thư mục cấu hình và sinh keyfile
RUN mkdir -p /etc/mongo && \
    openssl rand -base64 756 > /etc/mongo/keyfile && \
    chown 999:999 /etc/mongo/keyfile && \
    chmod 400 /etc/mongo/keyfile

# Copy script khởi tạo vào image
COPY mongo-init.sh /usr/local/bin/mongo-init.sh
RUN chmod +x /usr/local/bin/mongo-init.sh

# Sử dụng script làm Entrypoint để kiểm soát 4 Phases khởi động
ENTRYPOINT ["/usr/local/bin/mongo-init.sh"]