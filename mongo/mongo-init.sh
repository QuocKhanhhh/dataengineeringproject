#!/bin/bash
set -e

# Lấy biến môi trường từ docker-compose
ADMIN_USER="${MONGO_INITDB_ROOT_USERNAME}"
ADMIN_PASS="${MONGO_INITDB_ROOT_PASSWORD}"
APP_USER="${RSS_NEWS_USER}"
APP_PASS="${MONGO_PASSWD}"

echo ">>> [Phase 1] Starting temporary mongod WITHOUT auth..."
# Chạy mongod ở chế độ nền (fork) để cấu hình
mongod --replSet rs0 --bind_ip_all --fork --logpath /tmp/mongod-init.log

# Đợi cho đến khi database sẵn sàng phản hồi
until mongosh --port 27017 --quiet --eval "db.adminCommand('ping')" &>/dev/null; do
    echo ">>> Waiting for MongoDB startup..."
    sleep 2
done

# ════════════════════════════════════════════════════════════
# PHASE 2 — Khởi tạo Replica Set
# ════════════════════════════════════════════════════════════
echo ">>> [Phase 2] Checking Replica Set status..."
RS_STATUS=$(mongosh --port 27017 --quiet --eval "try { rs.status().ok } catch(e) { 0 }" 2>/dev/null || echo "0")

if [ "$RS_STATUS" != "1" ]; then
    echo ">>> Initiating replica set 'rs0'..."
    mongosh --port 27017 --quiet --eval 'rs.initiate({_id: "rs0", members: [{_id: 0, host: "localhost:27017"}]})'
    
    echo ">>> Waiting for node to become PRIMARY..."
    until mongosh --port 27017 --quiet --eval "db.hello().isWritablePrimary" | grep -q "true"; do
        sleep 2
    done
    echo ">>> Node is now PRIMARY."
else
    echo ">>> Replica set already initiated."
fi

# ════════════════════════════════════════════════════════════
# PHASE 3 — Tạo Users (Dùng Localhost Exception)
# ════════════════════════════════════════════════════════════
echo ">>> [Phase 3] Configuring Users..."
mongosh --port 27017 admin <<EOF
  // 1. Tạo Root User (Admin)
  if (!db.getUser("${ADMIN_USER}")) {
      db.createUser({
          user: "${ADMIN_USER}",
          pwd: "${ADMIN_PASS}",
          roles: [{ role: "root", db: "admin" }]
      });
      print(">>> Root user '${ADMIN_USER}' created.");
  }

  // 2. Tạo Role tùy chỉnh cho App
  if (!db.getRole("listDatabasesRole")) {
      db.createRole({
          role: "listDatabasesRole",
          privileges: [{ resource: { cluster: true }, actions: ["listDatabases"] }],
          roles: []
      });
      print(">>> Custom role 'listDatabasesRole' created.");
  }

  // 3. Tạo App User trong database của nó
  var appDB = db.getSiblingDB("${APP_USER}");
  if (!appDB.getUser("${APP_USER}")) {
      appDB.createUser({
          user: "${APP_USER}",
          pwd: "${APP_PASS}",
          roles: [
              { role: "readWrite", db: "${APP_USER}" },
              { role: "readWrite", db: "test_${APP_USER}" },
              { role: "read",      db: "admin" },
              { role: "listDatabasesRole", db: "admin" }
          ]
      });
      print(">>> App user '${APP_USER}' created.");
  }
EOF

# ════════════════════════════════════════════════════════════
# PHASE 4 — Shutdown & Restart (Đảm bảo dọn dẹp sạch sẽ)
# ════════════════════════════════════════════════════════════
echo ">>> [Phase 4] Shutting down temporary instance..."

# Lấy PID của mongod đang chạy ngầm
TMP_PID=$(pgrep mongod)

# Tắt server (thử cả 2 cách để chắc chắn)
mongosh --port 27017 --eval "db.getSiblingDB('admin').shutdownServer({force: true})" 2>/dev/null || \
mongosh -u "${ADMIN_USER}" -p "${ADMIN_PASS}" --authenticationDatabase "admin" --eval "db.getSiblingDB('admin').shutdownServer({force: true})" 2>/dev/null || true

# CHỐT CHẶN: Đợi cho đến khi tiến trình mongod cũ biến mất hẳn
echo ">>> Waiting for process $TMP_PID to terminate..."
while ps -p $TMP_PID > /dev/null; do 
    sleep 1
done

# Xóa file lock thủ công nếu nó vẫn còn (đề phòng)
rm -f /data/db/mongod.lock

echo ">>> Clean shutdown complete. Restarting with KeyFile..."
echo "--------------------------------------------------------"

# Chạy tiến trình chính thức (PID 1)
exec mongod --replSet rs0 --keyFile /etc/mongo/keyfile --bind_ip_all