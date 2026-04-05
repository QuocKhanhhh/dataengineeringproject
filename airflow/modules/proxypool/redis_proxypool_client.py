import redis
import json
from log import log

@log
class RedisProxyPoolClient:
    def __init__(self, redis_key, redis_config):
        self.key = redis_key
        self.config = redis_config
        self.redis = None

    def _connect(self):
        if self.redis is None:
            self.redis = redis.Redis(**self.config)

    def __enter__(self):
        self._connect()
        return self

    def override_proxies(self, proxies):
        self._connect()
        if not proxies:
            self.logger.warning("No proxies to update.")
            return
        try:
            with self.redis.pipeline() as pipe:
                pipe.delete(self.key)
                pipe.lpush(self.key, *proxies)
                pipe.execute()
            self.logger.info(f"Updated {len(proxies)} proxies.")
        except Exception as e:
            self.logger.error(f"Redis Push Error: {e}")

    def get_proxy(self):
        """Lấy proxy đầu tiên từ danh sách"""
        self._connect()
        try:
            proxy_raw = self.redis.lindex(self.key, 0)
            if proxy_raw:
                return json.loads(proxy_raw)
            return None
        except Exception as e:
            self.logger.error(f"Redis Get Error: {e}")
            return None

    def lpop_proxy(self):
        """Xóa proxy đầu tiên (thường gọi khi proxy đó bị hỏng)"""
        self._connect()
        try:
            self.redis.lpop(self.key)
            self.logger.info("Removed failed proxy from Redis.")
        except Exception as e:
            self.logger.error(f"Redis Lpop Error: {e}")

    def __exit__(self, exc_type, exc_val, exc_tb):
        if self.redis:
            self.redis.close()
            self.redis = None