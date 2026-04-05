#!/bin/sh

# Bước 1: Initiate replica set (chạy trước khi auth active)
echo "Initiating replica set..."
mongosh --host localhost:27017 <<-EOF
    rs.initiate({
        _id: "rs0",
        members: [ { _id: 0, host: "$(hostname):27017" } ]
    });
EOF
echo "Replica set initiated"

# Đợi primary được bầu xong
echo "Waiting for primary election..."
until mongosh --host localhost:27017 --eval \
    "db.runCommand({ isMaster: 1 }).ismaster" \
    --quiet 2>/dev/null | grep -q "true"; do
    echo "Waiting for primary..."
    sleep 2
done
echo "Primary is ready"

# Bước 2: Tạo admin user
# echo "Creating admin user..."
# mongosh --host localhost:27017 <<-EOF
#     use admin
#     db.createUser({
#         user: "${MONGO_ADMIN}",
#         pwd: "${MONGO_ADMIN_PASSWORD}",
#         roles: [
#             { role: "userAdminAnyDatabase", db: "admin" },
#             { role: "clusterManager",       db: "admin" },
#             { role: "root",                 db: "admin" }
#         ]
#     });
# EOF

# Bước 3: Tạo app user (dùng admin credentials)
echo "Creating app user..."
mongosh --host localhost:27017 \
    -u "${MONGO_ADMIN}" \
    -p "${MONGO_ADMIN_PASSWORD}" \
    --authenticationDatabase "admin" <<-EOF
    use admin
    db.runCommand({
        createRole: "listDatabases",
        privileges: [
            { resource: { cluster: true }, actions: ["listDatabases"] }
        ],
        roles: []
    });

    use ${RSS_NEWS_USER}
    db.createUser({
        user: "${RSS_NEWS_USER}",
        pwd: "${MONGO_ADMIN_PASSWORD}",
        roles: [
            { role: "readWrite",     db: "${RSS_NEWS_USER}"      },
            { role: "readWrite",     db: "test_${RSS_NEWS_USER}" },
            { role: "read",          db: "local"                 },
            { role: "listDatabases", db: "admin"                 },
            { role: "read",          db: "config"                },
            { role: "read",          db: "admin"                 }
        ]
    });
EOF

echo "MongoDB initialization complete"